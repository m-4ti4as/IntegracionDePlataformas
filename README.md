# Peluditos Pet Chile — Sistema Integrado de Gestión de Leads, Clientes y Campañas

Solución de automatización e integración de procesos de negocio desarrollada para **Peluditos Pet Chile** en el marco de la asignatura *Integración de Plataformas*. 

El sistema digitaliza la captura de prospectos (*Leads*), automatiza la emisión de cupones y notificaciones reales por correo electrónico, gestiona las tareas humanas de seguimiento comercial y consolida la conversión hacia *Clientes* activos mediante persistencia relacional.

El panel de la dueña registra interesados, mantiene su historial de compras y muestra las tareas de Flowable. El registro público se realiza en Google Forms. En el panel se puede registrar manualmente a quien necesite ayuda.

En la bandeja, la API reúne las fichas guardadas en SQLite y las tareas que entrega Flowable. Por ejemplo, cuando hay que generar un cupón, el worker pide la tarea a Flowable, recibe sus datos, obtiene el código de Java y comunica el resultado. Flowable guarda el avance del proceso en PostgreSQL. [Diagrama y función de cada componente](Arquitectura/README.md)

## Envío de cupones y campañas

Configura el servicio de correo desde la cuenta de Peluditos antes de iniciar el worker. Consulta la [activación de Gmail](google-correo/README.md) y el [resultado de las dos pruebas de envío](evidencias/pruebas-gmail.md). Los videos y las evidencias de la entrega 3 corresponden a la versión anterior.

---

## 1. Arquitectura de la Solución

La solución opera bajo una arquitectura desacoplada orientada a procesos (BPMN 2.0) gobernada por **Flowable Engine OSS**:

* **Diagrama de Arquitectura Actualizado:** Ver imagen y documentación en [`Arquitectura/`](./Arquitectura/).
* **Motor BPMN (`Flowable OSS`):** Orquesta el ciclo de vida de los procesos (`gestion-leads.bpmn` y `oportunidades-fechas.bpmn`), gestionando instancias, variables de estado y tareas humanas.
* **Interfaz Web Propia (`panel-peluditos/`):** Aplicación web desarrollada en Python/HTML/JS que permite a la emprendedora operar sin depender de Flowable Enterprise Forms.
* **Captura Externa (`google-forms/`):** Script en Google Apps Script (`Code.gs`) que envía automáticamente los registros del formulario web hacia el flujo de negocio.
* **Web Service de Negocio (`servicio-java/`):** Servicio REST desarrollado en Java (Maven / Jakarta REST) encargado de reglas de negocio, validación y generación de cupones promocionales.
* **External Worker (`worker-python/`):** Cliente autónomo en Python que consulta tareas externas en Flowable y coordina llamadas entre el servicio Java y las notificaciones.
* **Notificaciones Reales (`google-correo/`):** Módulo de integración encargado del envío efectivo de correos electrónicos con cupones y recordatorios.
* **Persistencia Relacional (`PostgreSQL`):** Almacena de forma independiente las tablas transaccionales del motor Flowable y las tablas de negocio (*Leads*, *Clientes*, *Cupones*, *Mascotas*), garantizando integridad y recuperación ante reinicios.

---

## 2. Estructura del Monorepo

```text
IntegracionDePlataformas/
├── Actas/                      # Actas semanales de reunión en Markdown y trazabilidad
├── Arquitectura/               # Diagrama de arquitectura actualizado (imagen y fuente)
├── BPMN/                       # Modelos editables (.bpmn) y exportaciones gráficas (.png)
├── docs/                       # Documentación técnica, persistencia y guía para la emprendedora
├── evidencias/                 # Capturas de pantalla y registros de ejecución
├── google-correo/              # Integración de envío real de correos electrónicos
├── google-forms/               # Script de captura desde Google Forms (Code.gs)
├── herramientas/               # Scripts auxiliares de instalación y configuración de motores
├── panel-peluditos/            # Interfaz web propia de la emprendedora
├── pruebas/                    # Matriz de pruebas funcionales, errores y persistencia
├── servicio-java/              # Web Service REST en Java (Maven)
├── Videos/                     # Enlaces organizados por entrega (Entrega-1 a Entrega-4)
├── worker-python/              # External Worker en Python para Flowable REST
├── Abrir Peluditos.cmd         # Lanzador simplificado de todos los servicios
├── Instalar Peluditos.cmd      # Instalador y preparador automatizado del entorno
├── configurar-google-forms.cmd # Utilidad de configuración para captura externa
├── config.example              # Plantilla de variables de entorno (sin secretos reales)
├── .gitignore                  # Exclusión de archivos locales (config.local, .runtime, etc.)
└── README.md                   # Documentación principal del proyecto
```

---

## 3. Tecnologías y Requisitos Previos

Para desplegar la solución en un entorno de destino (Windows 10/11 o Windows Server) se requiere:
* **Java JDK:** Versión 17 o superior.
* **Apache Maven:** Versión 3.8+ (para compilar `servicio-java`).
* **Python:** Versión 3.10 o superior (con `pip`).
* **PostgreSQL:** Versión 14 o superior.
* **Flowable OSS:** Binarios/WAR de Flowable REST desplegados mediante los scripts en `herramientas/`.

---

## 4. Configuración Externa (Portabilidad entre Entornos)

El sistema no contiene credenciales ni direcciones fijas (*hardcodeadas*) en su código fuente. Todos los parámetros variables se gestionan externamente:

1. Ubique el archivo plantilla **`config.example`** en la raíz del proyecto.
2. Cree una copia en la misma raíz con el nombre **`config.local`** (este archivo está excluido por `.gitignore` y nunca debe subirse al repositorio).
3. Complete en `config.local` los parámetros correspondientes a su servidor o entorno:
   * `FLOWABLE_BASE_URL`, `FLOWABLE_USER`, `FLOWABLE_PASS`: URL y credenciales de acceso a Flowable REST.
   * `JAVA_SERVICE_URL` / `JAVA_PORT`: Host y puerto del Web Service Java.
   * `PANEL_HOST` / `PANEL_PORT`: Dirección y puerto de la interfaz web propia.
   * `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASS`: Parámetros de conexión a PostgreSQL (para negocio y motor Flowable).
   * Parámetros de cuenta de correo para el módulo `google-correo`.

---

## 5. Instalación, Orden de Inicio y Comprobación
## Instalación en Windows

1. Extrae el ZIP completo en Windows 11 x64. Con internet, abre **Instalar Peluditos.cmd** y espera el mensaje **Instalación completada**. Solo tendrás que confirmar el aviso de Windows si hay que instalar Microsoft Visual C++ x64. Si pide reiniciar, vuelve a ejecutar el mismo CMD después de reiniciar.
2. Abre **Abrir Peluditos.cmd** cada vez que uses el programa. Comprueba los requisitos, inicia PostgreSQL, Flowable OSS 7.2.0, el servicio Java, el panel y el worker. Publica los BPMN cuando corresponde y abre el panel en el navegador. Presiona **Enter** en la ventana de inicio al terminar.

El ZIP privado tiene las conexiones de Gmail y Google Forms preparadas. El repositorio usa `config.example` como plantilla y permite comprobar el arranque con las integraciones pendientes de configurar. Para demostrar los recorridos con correo desde una copia pública, configura primero los servicios. [Configuración de Google Forms](google-forms/README.md) · [Configuración de Gmail](google-correo/README.md)

Se usan PostgreSQL en 5432, Flowable en 8080, Java en 8091 y el panel en 8092. Si el arranque falla, la ventana indica la etapa y los registros quedan en `.runtime/registros`. [Guía de despliegue](docs/despliegue.md) · [Pruebas de instalación](evidencias/pruebas-instalacion.md)

### A. Preparación e Instalación
1. Asegúrese de tener instalados Java, Maven, Python y PostgreSQL, y configurado su archivo `config.local`.
2. Ejecute **`Instalar Peluditos.cmd`** (o los scripts individuales dentro de `herramientas/`) para instalar dependencias, compilar el servicio Java y preparar los esquemas de bases de datos en PostgreSQL.

### B. Orden de Inicio de los Componentes
Al ejecutar **`Abrir Peluditos.cmd`**, el sistema levanta los componentes en la siguiente secuencia lógica:
1. **Motor de Base de Datos PostgreSQL** (servicio activo).
2. **Flowable REST Engine** (motor BPMN conectado a PostgreSQL).
3. **Web Service Java (`servicio-java`)** (operaciones de negocio y cupones).
4. **External Worker (`worker-python`)** (suscripción a tareas externas y `google-correo`).
5. **Interfaz Web (`panel-peluditos`)** (apertura automática en el navegador).

### C. Procedimiento de Comprobación y Persistencia
1. Ingrese un nuevo prospecto (*Lead*) desde el panel web o mediante Google Forms.
2. Verifique que el proceso inicia en Flowable, el *worker* invoca al servicio Java y se envía el correo con el cupón.
3. Complete la tarea humana de venta en la bandeja del panel y confirme que el registro pasa a estado **Cliente**.
4. **Prueba de persistencia:** Detenga los servicios, vuelva a ejecutar `Abrir Peluditos.cmd` y verifique en el panel que tanto el *Cliente* como el historial del proceso siguen disponibles en PostgreSQL.

## Demostración
1. Registra una respuesta en Google Forms y abre el panel. Con el worker activo, aparecerá un interesado con su mascota y una tarea de seguimiento. También puedes usar **Registrar interesado**.
2. En **Hoy**, marca **Compró** e indica producto y monto. En **Contactos** se registra la primera venta y la ficha pasa a **Cliente**.
3. Para el cumpleaños de esa mascota, pulsa **Preparar correo** y luego **Iniciar tareas de envío**. La dueña revisa el mensaje en **Hoy**, aprueba el envío real y puede marcar **No compró** en el seguimiento. La oportunidad queda cerrada sin compra. La persona conserva su estado de **Cliente** y su venta anterior.
4. Reinicia el panel y consulta otra vez la ficha, la venta y la oportunidad. En SQLite están en `clientes`, `ventas` y `oportunidades`. PostgreSQL guarda las instancias, tareas e historial de Flowable. Puedes dejar una tarea pendiente, reiniciar el motor y retomarla en la bandeja.

---

## 6. Documentación Adicional y Evolución del Proyecto

* **Modelos BPMN:** Archivos editables `.bpmn` y diagramas `.png` en [`BPMN/`](./BPMN/).
* **Guía de Uso para la Emprendedora y Manuales Técnicos:** Disponibles en [`docs/`](./docs/).
* **Pruebas Funcionales y Manejo de Errores:** Detalladas en [`pruebas/`](./pruebas/).
* **Actas de Reunión:** Historial de trabajo colaborativo en [`Actas/`](./Actas/).
* **Videos de Entrega Final (Entrega 4):** Enlaces directos en [`Videos/Entrega-4/README.md`](./Videos/Entrega-4/README.md).  El [índice de videos](Videos/README.md) Reúne los tres enlaces de la entrega final y conserva los guiones de la entrega anterior.

Para ejecutar la prueba integrada con la configuración del proyecto, usa PowerShell con los cuatro servicios activos.

    powershell -NoProfile -ExecutionPolicy Bypass -File .\herramientas\iniciar-python.ps1 "pruebas\smoke.py"
---

## 7. Limitaciones Conocidas y Tareas Manuales
* **Credenciales de correo:** El módulo `google-correo` requiere configurar una contraseña de aplicación (App Password) válida en `config.local` para evitar bloqueos de autenticación SMTP/API.
* **Dependencia de arranque:** PostgreSQL debe encontrarse operativo antes de iniciar Flowable REST para evitar errores de conexión inicial.

