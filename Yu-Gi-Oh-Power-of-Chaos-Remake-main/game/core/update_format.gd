class_name UpdateFormat
extends RefCounted
## Las unidades del aviso de actualizacion, en un solo sitio: «كيلو» por debajo de un ميجا y
## «ميجا» de ahi en adelante, con un decimal. Los digitos salen latinos porque los imprime %.1f, y
## el jugador lee la version en latino al lado: una pantalla con 2.1.3 y ١٣٠ parece dos programas.
##
## Existe porque el aviso del APK mostraba un porcentaje pelado (release_footer.gd:397) y 130 MB y
## 25 KB se veian iguales detras de un 40%: el jugador no podia saber que estaba bajando.


static func size(bytes: int) -> String:
	var b := maxi(bytes, 0)
	if b >= 1024 * 1024:
		return "%.1f ميجا" % (float(b) / (1024.0 * 1024.0))
	return "%.1f كيلو" % (float(b) / 1024.0)


## «%s من %s» con lo descargado primero y el total despues, que es el orden que pidio el dueno.
static func of(done: int, total: int) -> String:
	return "%s من %s" % [size(done), size(total)]
