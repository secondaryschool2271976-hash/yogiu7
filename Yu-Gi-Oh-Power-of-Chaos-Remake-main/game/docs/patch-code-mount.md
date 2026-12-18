# Que codigo puede viajar en un parche

Un parche es un .pck montado al arrancar. El motor resuelve algunas cosas **antes** de montarlo y
otras **despues**; solo las de despues se pueden sustituir. La regla practica:

> Si el cargador no expone algo desde el principio, esa funcion no podra viajar nunca en un parche.

## Lo que el motor ya ha resuelto antes del montaje (fijo para siempre)

- El script de cada autoload: el motor lo compila y lo instancia antes de que PatchBoot monte nada.
  Un parche que cambie `autoload/save_data.gd` **no se aplica** (medido: `SaveData.VERSION` se queda
  en el valor del build).
- `project.godot`: autoloads, escenas principales, ajustes de proyecto.
- El script de la escena principal y cualquier recurso precargado en el arranque.

## Lo que si viaja

- Todo lo que se carga con `load()` **despues** del montaje: scripts, escenas, texturas.
  Medido en el juego: una clase normal con `class_name` si toma el parche (`OnlineDeckGate.MAIN_MIN`
  40 -> 41); medido aislado: una implementacion cargada por un cargador tambien, y el
  comportamiento cambia de verdad (suma de pares 30 -> suma de impares 25 con el mismo `res://`).

## El contrato del cargador

`autoload/save_data.gd` es un cargador fino; el cuerpo vive en `impl/save_impl.gd`. Para que un
parche pueda cambiar el guardado:

1. **Metodos**: el cargador debe reenviar *todos* los metodos que un parche pueda querer cambiar.
   Hoy reenvia los 52 publicos; los 24 privados se quedan dentro del impl y no son alcanzables desde
   fuera. Un metodo nuevo que solo exista en el impl no se puede llamar desde el juego hasta que el
   cargador lo reenvie, y eso ya es un bootstrap.
2. **Propiedades y constantes**: solo via `_get`/`_set`. `data`, `persistence_error` y las constantes
   (`FAVORITE_CARD`, `ONLINE_DECK_KEY`, `VERSION`...) se leen del impl en tiempo de ejecucion, asi
   que los ~250 sitios que hacen `SaveData.data` funcionan sin tocarlos.
3. **Funciones estaticas**: no se pueden parchear. Una llamada estatica se resuelve en el script que
   el motor ya tiene; tienen que ser metodos de instancia en el impl, y el cargador los reenvia.
4. **Señales**: el cargador declara `saved` y la reemite cuando el impl la emite.

## Consecuencia

El cargador se escribe generoso **una vez**, en el bootstrap, o la funcion que se olvide queda
fuera del alcance de los parches para siempre. El bootstrap es un unico build completo; despues de
eso, los cambios de comportamiento del guardado viajan en parches pequeños.

## Estado medido de esta rama

- El juego arranca con el cargador y sin errores de script.
- Ida y vuelta real del guardado: un proceso escribe (`write_ok=true`, marca `base-write`), otro
  proceso distinto la lee (`read_marker=base-write`, 8 claves, `system.json` de 404 B en disco).
- Sin impl (`impl_missing`): el juego sigue, `data` queda vacio, sin errores de script.
- El test que carga el script a mano (`tests/unlock_revert_test.gd`) sigue pasando.
- **Sin medir todavia**: un parche que sustituya `impl/save_impl.gd` cambiando el comportamiento del
  guardado, montado desde un autoload anterior al cargador, con el archivo existente aun legible.

## Lo que el build de bootstrap tiene que traer (esto es lo que compra la instalacion unica)

Para que los arreglos futuros viajen como parches, el build de bootstrap debe incluir, ya resuelto
por el motor antes del montaje:

1. **PatchBoot** como primer autoload: monta `user://patch/current.pck` con la comprobacion de
   firma y las reglas de base (version, plataforma, sha256). Sin el, no hay montaje.
2. **PatchFetch** como segundo autoload: descarga el manifiesto y el parche, con reintentos de
   conectividad y reanudacion solo contra el mismo `patch_sha256`.
3. **Los cargadores** de cada autoload cuyo comportamiento se quiera poder parchear. Hoy:
   `autoload/save_data.gd` (cargador) + `impl/save_impl.gd` (cuerpo). Un autoload sin cargador no
   puede cambiar nunca por parche.
4. **La clave publica** (`core/patch_public_key.gd`) y `project.godot` con el orden de autoloads:
   cambiar cualquiera de los dos ya es otro build completo.
5. **La escena principal y todo lo que se precargue al arrancar** antes del montaje.

Todo lo que falte de esta lista queda fuera del alcance de los parches para siempre. Es un build
completo, una sola vez; despues de eso, los arreglos de comportamiento viajan en parches pequeños.
