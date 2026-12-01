# Despliegue local

Extrae el ZIP completo en un computador Windows 11 x64. Ejecuta **Instalar Peluditos.cmd** con internet y espera que todas las etapas muestren **OK**. El instalador prepara las dependencias y la base, incluida la comprobación de Microsoft Visual C++ v14 x64. Si Visual C++ falta, descarga el instalador oficial y comprueba su firma antes de abrirlo. Windows pedirá autorización para esa instalación. Si pide reiniciar, ejecuta nuevamente el CMD después de reiniciar. [Microsoft Visual C++ Redistributable](https://learn.microsoft.com/en-us/cpp/windows/latest-supported-vc-redist/)

Después, ejecuta **Abrir Peluditos.cmd**. El comando verifica los requisitos y comprueba los servicios antes de abrir el navegador. Presiona **Enter** en la consola para terminar la sesión. La salida de Java, Flowable, panel y worker se guarda en `.runtime/registros`. El registro de PostgreSQL se guarda en `.runtime/postgresql/postgresql.log`.

El primer arranque de Flowable puede tardar varios minutos mientras inicializa su esquema. El paso 3 muestra cuánto tiempo lleva esperando y dispone de hasta cinco minutos para que el motor quede listo.

## Configuración

| Componente | Puerto local | Configuración |
| --- | ---: | --- |
| PostgreSQL de Flowable | 5432 | `FLOWABLE_DB_URL`, `FLOWABLE_DB_USER`, `FLOWABLE_DB_PASSWORD` |
| Flowable | 8080 | `FLOWABLE_PORT`, `FLOWABLE_USER`, `FLOWABLE_PASSWORD` |
| Jakarta REST | 8091 | `PELUDITOS_API_PORT` |
| Panel | 8092 | `PELUDITOS_UI_PORT`, `PELUDITOS_DB` |

Usa valores sin comillas en `config.local`. El comando de inicio calcula las direcciones a partir de los puertos. SQLite usa `data/negocio.sqlite3` de forma predeterminada. Si ya usas otra instalación, conserva su base de negocio y el directorio de PostgreSQL antes de actualizar.

El ZIP privado incluye las conexiones del formulario y de Gmail. El público permite comprobar el arranque con esas conexiones pendientes. [Configurar Google Forms](../google-forms/README.md) · [Configurar Gmail](../google-correo/README.md)

## Actualización y Git

Incorpora el contenido del ZIP público en la ubicación actual de Peluditos dentro del monorepo. Usa Git para revisar los cambios y preparar un commit. Puedes marcar la entrega con un tag. Las configuraciones privadas, las bases de datos, las descargas y los registros generados quedan en el equipo de destino.

Al actualizar los modelos, **Abrir Peluditos.cmd** publica los BPMN modificados en el repositorio de Flowable. Las instancias en curso conservan la versión con la que se iniciaron.
