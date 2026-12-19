package com.github.lalyos.jfiglet;

import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;

import java.io.IOException;
import java.net.InetSocketAddress;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;

public class FigletServer {

    public static void main(String[] args) throws IOException {
        HttpServer server = HttpServer.create(new InetSocketAddress("0.0.0.0", 8080), 0);

        server.createContext("/", FigletServer::handleRequest);
        server.start();

        System.out.println("JFiglet HTTP server started on port 8080");
    }

    private static void handleRequest(HttpExchange exchange) throws IOException {
        try (exchange) {
            if (!"GET".equals(exchange.getRequestMethod())) {
                exchange.getResponseHeaders().set("Allow", "GET");
                sendResponse(exchange, 405, "Method not allowed\n");
                return;
            }

            switch (exchange.getRequestURI().getPath()) {
                case "/health" -> sendResponse(exchange, 200, "OK\n");
                case "/figlet" -> generateBanner(exchange);
                default -> sendResponse(exchange, 404, "Not found\n");
            }
        }
    }

    private static void generateBanner(HttpExchange exchange) throws IOException {
        String query = exchange.getRequestURI().getRawQuery();

        if (query == null || !query.startsWith("text=") || query.contains("&")) {
            sendResponse(exchange, 400, "Expected one text parameter\n");
            return;
        }

        String text;

        try {
            text = URLDecoder.decode(query.substring(5), StandardCharsets.UTF_8);
        } catch (IllegalArgumentException e) {
            sendResponse(exchange, 400, "Invalid URL encoding\n");
            return;
        }

        if (text.isBlank() || !text.matches("[ -~]{1,100}")) {
            sendResponse(exchange, 400, "Text must contain 1-100 printable ASCII characters\n");
            return;
        }

        String banner;

        try {
            banner = FigletFont.convertOneLine(text);
        } catch (IOException | RuntimeException e) {
            sendResponse(exchange, 500, "Banner generation failed\n");
            return;
        }

        sendResponse(exchange, 200, banner);
    }

    private static void sendResponse(HttpExchange exchange, int status, String body) throws IOException {
        byte[] bytes = body.getBytes(StandardCharsets.UTF_8);
        exchange.getResponseHeaders().set("Content-Type", "text/plain; charset=UTF-8");
        exchange.sendResponseHeaders(status, bytes.length);
        exchange.getResponseBody().write(bytes);
    }
}
