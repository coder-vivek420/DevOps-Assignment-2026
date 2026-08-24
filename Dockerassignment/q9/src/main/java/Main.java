import com.sun.net.httpserver.HttpServer;
import java.io.*;
import java.net.*;
import java.sql.*;

public class Main {

    public static void main(String[] args) throws Exception {

        HttpServer server = HttpServer.create(new InetSocketAddress(8080), 0);

        server.createContext("/", exchange -> {

            String html = """
                    <html>
                    <body>
                    <h1>Create Database</h1>

                    <form method="POST" action="/create">
                        Username:
                        <input type="text" name="username">
                        <input type="submit" value="Create Database">
                    </form>

                    </body>
                    </html>
                    """;

            exchange.sendResponseHeaders(200, html.length());
            exchange.getResponseBody().write(html.getBytes());
            exchange.close();
        });

        server.createContext("/create", exchange -> {

            InputStreamReader isr =
                    new InputStreamReader(exchange.getRequestBody());
            BufferedReader br = new BufferedReader(isr);

            String data = br.readLine();
            String username = URLDecoder.decode(
                    data.split("=")[1], "UTF-8");

            username = username.replaceAll("[^a-zA-Z0-9_]", "");

            String url = "jdbc:mysql://mysql:3306/";
            String user = "root";
            String password = "root";

            try {
                Connection con = DriverManager.getConnection(url, user, password);

                Statement stmt = con.createStatement();

                stmt.executeUpdate("CREATE DATABASE IF NOT EXISTS " + username);

                String response =
                        "<h1>Database Created Successfully</h1>" +
                        "<p>Database Name: " + username + "</p>";

                exchange.sendResponseHeaders(200, response.length());
                exchange.getResponseBody().write(response.getBytes());

                con.close();

            } catch (Exception e) {

                String response =
                        "<h1>Error</h1><p>" + e.getMessage() + "</p>";

                exchange.sendResponseHeaders(500, response.length());
                exchange.getResponseBody().write(response.getBytes());
            }

            exchange.close();
        });

        server.start();

        System.out.println("Java application running on port 8080");
    }
}
