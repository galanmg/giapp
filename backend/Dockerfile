# Imagen de la API para el despliegue (Railway). Dos etapas: la primera compila
# el JAR con Maven y la segunda solo lleva Java para ejecutarlo.
#
# Las pruebas no se pasan aquí (necesitan MySQL): las pasa GitHub Actions.
# La configuración llega por variables de entorno (ver README, «Despliegue»).

FROM maven:3.9-eclipse-temurin-21 AS compilacion
WORKDIR /app
# Primero solo el pom: así las dependencias quedan en caché mientras no cambie
COPY pom.xml .
RUN mvn -q -B dependency:go-offline
COPY src ./src
RUN mvn -q -B -DskipTests package

FROM eclipse-temurin:21-jre
WORKDIR /app
COPY --from=compilacion /app/target/backend-*.jar giapp.jar
# Sin permisos de administrador dentro del contenedor
RUN useradd --system giapp
USER giapp
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "giapp.jar"]
