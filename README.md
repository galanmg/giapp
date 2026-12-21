# GIAPP · Gestión Integral de Aparcamiento

Aplicación multiplataforma para la gestión de aparcamientos en régimen de
alquiler mensual. Proyecto Intermodular del CFGS de Desarrollo de Aplicaciones
Multiplataforma (DAM), IES Juan Bosco, curso 2026/2027.

**Autor:** Andrés Moreno

---

## Qué resuelve

Los aparcamientos pequeños y medianos de pueblos y ciudades alquilan sus plazas
por meses, y los siguen gestionando con hojas de cálculo y recibos en papel. El
gestor no sabe qué plazas tiene libres, los cobros no tienen trazabilidad y el
control de accesos depende de una llave o un mando que no caduca cuando alguien
deja de pagar.

GIAPP reúne en un solo sistema el inventario de plazas, los contratos de
alquiler, la facturación periódica y el control de accesos.

## Quién lo usa

- **El gestor** administra sus aparcamientos, da de alta a los abonados, asigna
  plazas y lleva el control de los cobros.
- **El abonado** consulta su contrato y sus recibos, y entra al aparcamiento con
  un código QR que solo funciona si está al corriente de pago.

## Lo que tiene de particular

**Las plazas se miden en medias plazas.** Un coche ocupa dos, una moto ocupa
una. Así una plaza puede alojar un coche o dos motos, y el gestor configura
plaza por plaza qué cabe de verdad en cada hueco de su aparcamiento.

**La facturación se alinea al calendario.** Cada abonado elige si paga por
meses, trimestres, semestres o años, pero los periodos son los naturales: todos
los contratos semestrales facturan en enero y en julio. El primer recibo de un
contrato se prorratea hasta el cierre del periodo en curso.

**La luz se cobra por provisión y se regulariza.** Las plazas pueden tener
enchufe con contador. Cada recibo cobra una estimación por adelantado y ajusta
en el siguiente la diferencia con el consumo real, como hacen las compañías
eléctricas.

## Stack

| Capa | Tecnología |
|---|---|
| Backend | Spring Boot 3 · Java 21 · Maven |
| Persistencia | Spring Data JPA / Hibernate · MySQL 8 |
| Seguridad | Spring Security · JWT |
| API | REST documentada con OpenAPI / Swagger UI |
| Cliente | Flutter 3 (Dart) → Android y web/PWA |
| Entorno | Docker |

## Estructura

```
giapp/
├── .github/workflows/ integración continua (backend y frontend)
├── CLAUDE.md          contexto y reglas para los asistentes de IA
├── backend/           API REST en Spring Boot
├── frontend/          cliente Flutter
└── docs/
    ├── requisitos.md  requisitos funcionales y no funcionales
    ├── uml/           casos de uso, clases, arquitectura, flujo de datos y navegación
    └── wireframes/    prototipo de interfaz navegable
```
## Puesta en marcha

### Requisitos previos

- JDK 21
- Docker Desktop
- Flutter 3.47.5, para el cliente

El proyecto incluye el wrapper de Maven (`mvnw`), así que no hace falta tener
Maven instalado.

### Configuración

Las credenciales no se versionan. Copia las dos plantillas y rellénalas:

```
copy backend\.env.ejemplo backend\.env
copy backend\src\main\resources\application-local.properties.ejemplo backend\src\main\resources\application-local.properties
```

Las credenciales de los dos archivos deben coincidir entre sí.

### Arrancar

Levanta la base de datos:

```
cd backend
docker compose up -d
```

Espera a que MySQL termine de inicializarse. Para comprobarlo:

```
docker compose logs mysql
```

Cuando aparezca `ready for connections`, arranca la aplicación:

```
.\mvnw spring-boot:run
```

La API queda disponible en `http://localhost:8080` y su documentación, en
Swagger UI: `http://localhost:8080/swagger-ui.html`.

Con la API arrancada, abre otra terminal en la raíz del repositorio y lanza el
cliente Flutter en el navegador:

```
cd frontend
flutter pub get
flutter run -d chrome
```

Para el emulador de Android, crea antes un dispositivo virtual en Android Studio
(*Device Manager*) y arráncalo. Después, desde `frontend/`:

```
flutter run
```

La aplicación busca la API en `http://10.0.2.2:8080` en Android, que es como el
emulador ve el ordenador, y en `http://localhost:8080` en el navegador. Para
otra dirección, se indica al compilar:

```
flutter run --dart-define=API_URL=http://192.168.1.50:8080
```

Android solo permite `http` sin cifrar hacia `10.0.2.2` y `localhost`
(`android/app/src/main/res/xml/network_security_config.xml`): cualquier otra
dirección tiene que ser `https`.

Al arrancar con la base de datos vacía, la API carga unos datos de prueba: un
aparcamiento con dos plantas y seis plazas, tarifas, una promoción y dos
clientes con sus contratos y recibos. Los tres usuarios tienen la contraseña
`giapp1234`:

| Usuario | Rol |
|---|---|
| `gestor@giapp.com` | Gestor |
| `laura@giapp.com` | Cliente |
| `miguel@giapp.com` | Cliente |

## Pruebas e integración continua

- Backend: `.\mvnw test` desde `backend/`, con MySQL arrancado.
- Frontend: `flutter analyze` y `flutter test` desde `frontend/`.

Las pruebas del backend que arrancan Spring usan su propia base de datos,
`giapp_test`, para no tocar los datos de desarrollo: sus tablas se crean al
empezar y se borran al terminar, y no se cargan los datos de prueba. Hay que
crearla una vez, como `root` (por ejemplo, desde DBeaver), dando permiso al
mismo usuario de la aplicación (`MYSQL_USER` en el `.env`):

```sql
CREATE DATABASE giapp_test;
GRANT ALL PRIVILEGES ON giapp_test.* TO '<MYSQL_USER>'@'%';
```

Sin ella, las pruebas que usan la base de datos fallan al arrancar. En GitHub
Actions no hace falta: el MySQL del workflow ya la crea.

### Colección de Postman

[`docs/postman/`](docs/postman) tiene la colección de pruebas de la API (33
peticiones y 96 comprobaciones) y dos entornos, local y producción:

1. En Postman, *Import* y se arrastran los tres ficheros.
2. Se elige el entorno «GIAPP local» o «GIAPP producción» (arriba a la derecha).
3. En la colección, *Run* → *Run GIAPP · API*.

Recorre el acceso, las consultas del cliente y del gestor, las reglas de
negocio (plaza completa, datos no válidos), un ciclo completo de alta, cambio y
baja, y la seguridad (401 y 403). No deja rastro: los identificadores los toma
de las respuestas y lo único que crea lo borra al final. También se puede
lanzar sin instalar Postman, con Docker, desde `docs/postman/`:

```bash
docker run --rm -v "$(pwd):/etc/newman" postman/newman:6-alpine \
  run giapp.postman_collection.json -e giapp-local.postman_environment.json
```

Con la API en local, en ese caso, `baseUrl` tiene que ser
`http://host.docker.internal:8080`, porque `localhost` dentro del contenedor no
es el ordenador.

Cada push a GitHub lanza el workflow de la carpeta que ha cambiado: el del
backend compila y pasa las pruebas contra un MySQL de servicio, y el del
frontend pasa el análisis y las pruebas de Flutter.

## Despliegue

| Pieza | Dónde | Cómo se publica |
|---|---|---|
| API y MySQL | Railway | Desde GitHub, con `backend/Dockerfile` |
| App web | GitHub Pages (`https://galanmg.github.io/giapp/`) | Workflow `web.yml`, al cambiar el frontend en `main` |
| APK de Android | Versiones (*releases*) de GitHub | Workflow `apk.yml`, al subir una etiqueta `vX.Y.Z` |

### API en Railway

1. Nuevo proyecto → **Deploy from GitHub repo** → este repositorio.
2. En el servicio de la API, *Settings*: **Root Directory** `backend` (Railway
   encuentra el `Dockerfile`) y **Branch** `main`.
3. En el proyecto, **+ Create → Database → MySQL**.
4. En el servicio de la API, *Variables*. Los valores con `${{ }}` son
   referencias al servicio MySQL, que Railway sustituye:

   | Variable | Valor |
   |---|---|
   | `SPRING_DATASOURCE_URL` | `jdbc:mysql://${{MySQL.MYSQLHOST}}:${{MySQL.MYSQLPORT}}/${{MySQL.MYSQLDATABASE}}` |
   | `SPRING_DATASOURCE_USERNAME` | `${{MySQL.MYSQLUSER}}` |
   | `SPRING_DATASOURCE_PASSWORD` | `${{MySQL.MYSQLPASSWORD}}` |
   | `GIAPP_JWT_SECRETO` | Una clave aleatoria de 32 caracteres o más, distinta de la local |
   | `GIAPP_JWT_EXPIRACION_MS` | `86400000` (un día) |
   | `GIAPP_CORS_ORIGENES` | `https://galanmg.github.io` |
   | `SPRING_JPA_SHOW_SQL` | `false` |

5. *Settings → Networking → Generate Domain*: da la dirección pública de la
   API (`https://...up.railway.app`). Railway pasa el puerto en `PORT`, que la
   API ya lee.

La API crea las tablas al arrancar y, con la base de datos vacía, carga los
mismos datos de prueba que en local (las cuentas de la tabla de arriba).
Comprobación: `https://<dirección>/swagger-ui.html`.

### Web y APK

1. *Settings → Secrets and variables → Actions → Variables*: `API_URL` con la
   dirección pública de la API, sin barra final.
2. *Settings → Pages → Source*: **GitHub Actions**.
3. La web se publica al llegar a `main` un cambio del frontend, o a mano desde
   *Actions → Publicar la web → Run workflow*.
4. El APK: `git tag v1.0.0` y `git push origin v1.0.0`. El workflow crea la
   versión con `giapp.apk` adjunto. Va firmado con la clave de depuración de
   Flutter: se instala en el emulador o en un móvil, no vale para Google Play.

## Documentación

| Documento | Qué contiene |
|---|---|
| [`docs/requisitos.md`](docs/requisitos.md) | 56 requisitos funcionales y 18 no funcionales |
| [`docs/uml/`](docs/uml) | Diagramas de casos de uso, de clases, de base de datos, de arquitectura, de flujo de datos y de navegación |
| [`docs/wireframes/index.html`](docs/wireframes/index.html) | Prototipo de interfaz, navegable en el navegador |

Los diagramas están escritos en PlantUML. Cada `.puml` tiene su `.png` al lado
para poder verlos sin instalar nada.

## Cómo ver el prototipo

Abre `docs/wireframes/index.html` en cualquier navegador. Las pantallas están
enlazadas entre sí, así que se puede recorrer el flujo completo haciendo clic.

## Herramientas de desarrollo

IntelliJ IDEA Community para el backend, VS Code con la extensión de Flutter
para el cliente, y Android Studio para el emulador. La IA utilizada es Claude
(Claude Code en el terminal y Claude en interfaz de chat para el diseño de la
arquitectura), con el contexto y las reglas de trabajo recogidos en
[`CLAUDE.md`](CLAUDE.md).
