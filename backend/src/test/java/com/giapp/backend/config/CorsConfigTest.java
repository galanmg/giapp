package com.giapp.backend.config;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;

import static org.assertj.core.api.Assertions.assertThat;

// Los orígenes CORS salen de giapp.cors.origenes, como pasará en producción con
// la variable GIAPP_CORS_ORIGENES (aquí se fija como propiedad de la prueba)
@SpringBootTest(properties = "giapp.cors.origenes=http://localhost:*,https://galanmg.github.io")
@ActiveProfiles("test")
class CorsConfigTest {

    // Por su nombre: Spring MVC registra otra fuente de CORS del mismo tipo
    @Autowired
    @Qualifier("corsConfigurationSource")
    private CorsConfigurationSource fuente;

    private CorsConfiguration configuracion() {
        return fuente.getCorsConfiguration(new MockHttpServletRequest("GET", "/api/perfil"));
    }

    @Test
    void admiteLaWebPublicadaYLocalhost() {
        assertThat(configuracion().checkOrigin("https://galanmg.github.io"))
                .isEqualTo("https://galanmg.github.io");
        assertThat(configuracion().checkOrigin("http://localhost:54321"))
                .isEqualTo("http://localhost:54321");
    }

    @Test
    void rechazaOtrosOrigenes() {
        assertThat(configuracion().checkOrigin("https://otra-web.example")).isNull();
        // Mismo dominio sin HTTPS: no es el origen de la web publicada
        assertThat(configuracion().checkOrigin("http://galanmg.github.io")).isNull();
    }
}
