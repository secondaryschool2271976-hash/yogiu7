extends RefCounted
## Clave PUBLICA con la que se firma el manifiesto del parche. Viaja dentro del APK.
##
## La privada no esta aqui ni en ningun sitio de este repositorio: vive como secreto de GitHub
## Actions (PATCH_SIGNING_KEY) y el dueño guarda una copia fuera de linea. Ver
## docs/patch-pipeline.md, seccion de rotacion.
##
## UN PARCHE NO PUEDE TRAER UNA CLAVE NUEVA: el cliente lee esta clave ANTES de montar nada, asi
## que rotar la clave es cambiar este archivo y sacar un APK completo.
const PEM := """-----BEGIN PUBLIC KEY-----
MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEA9uK/NSPHCi+qFp7iaSSe
yUfknO3ufJt2uPMBwbfk0D2OeUw7XWDY4x62N9u7CePMShMj/RifzxbBP+CfjRDO
0PPKFEUPWvGPfeRqaafKa7q4VXI/B+XJM1yZ64wr/ClFDq9gYOsO1euPkltjkGgt
1oUXqlmSMAzCpAlmG4HtAw1gF+uCdLSSZhTm/MQ2UIo2ArnAq/qczqYYLdUBbRA6
b4//6eClpj7asW19KFMs0RzHhM+4bRLyTsKM7ZP0jqpkKZ8egyGEu7RuoYz1tJhV
GbwGwk9/ibAYKdj1hM8t+KrNRfAoJ+zUygpxeAR8jLot2sQqIb8nemvRBsTlBVud
BQIDAQAB
-----END PUBLIC KEY-----"""
