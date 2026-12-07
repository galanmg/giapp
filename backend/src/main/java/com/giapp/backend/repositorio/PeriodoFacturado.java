package com.giapp.backend.repositorio;

import java.time.LocalDate;

// Un periodo que ya tiene recibo: el contrato y el inicio del periodo. Es lo único que
// necesita la generación para no repetir recibos, sin cargar los recibos enteros.
public record PeriodoFacturado(
        Long contratoId,
        LocalDate periodoInicio
) {
}
