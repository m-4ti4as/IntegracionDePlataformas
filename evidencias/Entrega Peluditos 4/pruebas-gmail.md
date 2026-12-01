# Pruebas de envío con Gmail

Fecha de ejecución. 29 de noviembre de 2026, 03:53 (Chile).

Las pruebas se ejecutaron con Flowable OSS 7.2, el panel, el external worker y el servicio Jakarta REST. Se usaron una ficha ficticia, una base de negocio SQLite separada y una instancia de Flowable con H2 para la prueba. El destinatario en ambos casos fue el buzón de Peluditos. El servicio exige la clave privada de Apps Script para aceptar un envío.

| Escenario | Resultado | Instancia de Flowable |
| --- | --- | --- |
| Registro de un interesado y envío automático de su cupón del 10 % | El cupón llegó a Recibidos. La tarea de seguimiento apareció y la instancia finalizó al registrar la compra de prueba. | `87518cb4-ebc1-11f1-b7e5-0a002700000e` |
| Preparación de un saludo de cumpleaños, edición y aprobación desde el panel | Gmail recibió el texto editado. La oportunidad pasó a seguimiento y la instancia finalizó al registrar que no se concretó la compra. | `8d9e407c-ebc1-11f1-b7e5-0a002700000e` |

La tabla `envios` registró dos confirmaciones de Google. Gmail mostró un mensaje de cada tipo en Recibidos. Una solicitud previa sin clave recibió `denegado` con HTTP 200.
