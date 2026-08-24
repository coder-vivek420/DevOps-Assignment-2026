FROM maven:3.9-eclipse-temurin-17
WORKDIR /app
COPY pom.xml .
COPY src ./src
RUN mvn dependency:resolve
RUN mvn compile
EXPOSE 8080
CMD ["mvn", "exec:java", "-Dexec.mainClass=Main"]
