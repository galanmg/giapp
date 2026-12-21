package com.giapp.backend.dto;

import java.time.LocalDate;

// Un cambio de plaza del histórico de un contrato (RF-24)
public record CambioPlazaRespuesta(
        LocalDate fecha,
        String plantaAnterior,
        String plazaAnterior,
        String plantaNueva,
        String plazaNueva
) {
}
