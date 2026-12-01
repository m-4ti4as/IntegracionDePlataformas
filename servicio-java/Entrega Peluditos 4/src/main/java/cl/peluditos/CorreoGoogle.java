package cl.peluditos;

import com.fasterxml.jackson.databind.ObjectMapper;
import jakarta.ws.rs.BadRequestException;
import jakarta.ws.rs.WebApplicationException;
import java.io.IOException;
import java.net.URI;
import java.net.http.*;
import java.time.Duration;
import java.util.Map;

final class CorreoGoogle {
    private static final ObjectMapper JSON = new ObjectMapper();
    private static final HttpClient HTTP = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(8)).build();

    static String enviar(String id, String destino, String asunto, String mensaje) {
        if (id == null || !id.matches("[A-Za-z0-9_:-]{1,160}") || destino == null ||
            !destino.matches("[^\\s@,;<>]+@[^\\s@,;<>]+\\.[^\\s@,;<>]+") ||
            asunto == null || asunto.isBlank() || asunto.length() > 250 || asunto.contains("\r") || asunto.contains("\n") ||
            mensaje == null || mensaje.isBlank() || mensaje.length() > 20000)
            throw new BadRequestException("Revisa el destinatario, asunto, mensaje e identificador de envío.");
        String prueba = System.getenv("PELUDITOS_CORREO_PRUEBA");
        if (prueba != null && !prueba.isBlank() && !prueba.equalsIgnoreCase(destino))
            throw new WebApplicationException("Destinatario fuera de la prueba.", 403);
        String url = System.getenv("PELUDITOS_CORREO_URL");
        String clave = System.getenv("PELUDITOS_CORREO_CLAVE");
        if (url == null || !url.matches("https://script\\.google\\.com/macros/s/[\\w-]+/exec") ||
            clave == null || clave.length() < 32) throw new WebApplicationException("Configura el correo de Peluditos.", 503);
        return consultar(URI.create(url), Map.of("id",id,"destinatario",destino,"asunto",asunto,"mensaje",mensaje,"clave",clave));
    }

    static String consultar(URI url, Map<String,String> datos) {
        try {
            var solicitud = HttpRequest.newBuilder(url).timeout(Duration.ofSeconds(22))
                .header("Content-Type", "application/json").POST(HttpRequest.BodyPublishers.ofByteArray(JSON.writeValueAsBytes(datos))).build();
            var respuesta = HTTP.send(solicitud, HttpResponse.BodyHandlers.ofString());
            if (respuesta.statusCode() == 302 || respuesta.statusCode() == 303) {
                URI lectura = URI.create(respuesta.headers().firstValue("Location").orElse(""));
                if (!"https".equals(lectura.getScheme()) || !"script.googleusercontent.com".equals(lectura.getHost()))
                    throw new WebApplicationException("Redirección inesperada de Google.", 502);
                respuesta = HTTP.send(HttpRequest.newBuilder(lectura).timeout(Duration.ofSeconds(10)).GET().build(),
                                      HttpResponse.BodyHandlers.ofString());
            }
            if (respuesta.statusCode() != 200) throw new WebApplicationException("Google no confirmó el envío.", 502);
            String estado = JSON.readTree(respuesta.body()).path("estado").asText();
            return switch (estado) {
                case "aceptado" -> estado;
                case "revisar" -> throw new WebApplicationException("Envío pendiente de verificación.", 409);
                case "denegado" -> throw new WebApplicationException("Google rechazó la clave.", 403);
                case "invalido" -> throw new BadRequestException("Google rechazó los datos del correo.");
                case "sin_cuota", "ocupado" -> throw new WebApplicationException("Correo pendiente.", 429);
                default -> throw new WebApplicationException("Respuesta inesperada de Google.", 502);
            };
        } catch (IOException ex) {
            throw new WebApplicationException("Sin confirmación de Google.", 502);
        } catch (InterruptedException ex) {
            Thread.currentThread().interrupt();
            throw new WebApplicationException("Consulta interrumpida.", 503);
        }
    }
}
