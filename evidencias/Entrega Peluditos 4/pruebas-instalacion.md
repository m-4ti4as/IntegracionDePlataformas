# Pruebas de instalación y arranque

Fecha. 29 de noviembre de 2026.

| Prueba | Resultado |
| --- | --- |
| Abrir la copia pública recién extraída y sin dependencias | El arranque informó el requisito faltante y se detuvo antes de iniciar servicios. |
| Ejecutar el instalador de la copia pública | Completó las ocho etapas. Preparó el entorno Python, compiló Java y creó una base nueva en PostgreSQL. |
| Primer inicio de la copia pública | PostgreSQL respondió. Flowable arrancó y desplegó dos BPMN. El servicio Java, el panel y el worker quedaron disponibles. |
| Segundo inicio de la copia pública | Reconoció los BPMN ya desplegados y completó el arranque sin duplicar el despliegue. |
| Instalación y arranque de la copia privada | Reconoció las configuraciones de Google Forms y Gmail. Creó una base nueva de PostgreSQL, inició los servicios y comprobó la bandeja. |
| Validación del instalador oficial de Visual C++ v14 x64 | Se descargó y Windows confirmó la firma de Microsoft Corporation. El equipo de prueba ya tenía Visual C++ y la comprobación del registro y las DLL pasó. |

Las pruebas se realizaron en carpetas separadas en Windows 11 x64, reutilizando paquetes oficiales y herramientas disponibles en el equipo. El modo de comprobación mantuvo cerrado el navegador y detuvo los servicios tras verificar el arranque. Queda por probar la instalación de Visual C++ desde cero en la máquina virtual.

## Primer inicio en la máquina virtual

El instalador de la copia privada completó sus etapas. El registro de Flowable mostró conexión con PostgreSQL seguida de la configuración de sus motores internos, etapa en la que el iniciador agotó el límite de 90 segundos. Se amplió la espera de Flowable a 300 segundos, con avisos cada 15 segundos, y se dio más tiempo a la primera publicación de los BPMN. El arranque corregido completó sus cinco etapas en la prueba de Windows del equipo anfitrión.

[Evidencia de los dos envíos con Gmail](pruebas-gmail.md)
