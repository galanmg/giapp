package com.giapp.backend.modelo;

import com.giapp.backend.modelo.enums.Periodicidad;
import com.giapp.backend.modelo.enums.TipoVehiculo;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.LocalDate;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertSame;

// El cambio de plaza de Contrato.cambiarPlaza() y su registro en el histórico (RF-24)
class ContratoTest {

    private final Plaza s101 = new Plaza("S1-01", 2, true, null);
    private final Plaza s102 = new Plaza("S1-02", 2, true, null);
    private final Plaza pb01 = new Plaza("PB-01", 2, true, null);

    private final Contrato contrato = new Contrato(LocalDate.of(2026, 3, 1), Periodicidad.MENSUAL,
            new BigDecimal("45.00"), null, s101,
            new Vehiculo("CR 3450 X", "Peugeot", "306", TipoVehiculo.COCHE, null));

    @Test
    @DisplayName("Cambiar de plaza mueve el contrato a la plaza nueva")
    void cambiarPlazaMueveElContrato() {
        contrato.cambiarPlaza(s102, LocalDate.of(2026, 12, 21));

        assertSame(s102, contrato.getPlaza());
    }

    @Test
    @DisplayName("El cambio guarda la plaza de la que sale, la plaza a la que va y la fecha")
    void elCambioGuardaLasDosPlazasYLaFecha() {
        LocalDate hoy = LocalDate.of(2026, 12, 21);

        CambioPlaza cambio = contrato.cambiarPlaza(s102, hoy);

        assertSame(contrato, cambio.getContrato());
        assertSame(s101, cambio.getPlazaAnterior());
        assertSame(s102, cambio.getPlazaNueva());
        assertEquals(hoy, cambio.getFecha());
    }

    @Test
    @DisplayName("En un segundo cambio, la plaza anterior es la del primer cambio, no la original")
    void dosCambiosSeguidos() {
        contrato.cambiarPlaza(s102, LocalDate.of(2026, 12, 1));

        CambioPlaza segundo = contrato.cambiarPlaza(pb01, LocalDate.of(2026, 12, 21));

        assertSame(s102, segundo.getPlazaAnterior());
        assertSame(pb01, segundo.getPlazaNueva());
        assertSame(pb01, contrato.getPlaza());
    }
}
