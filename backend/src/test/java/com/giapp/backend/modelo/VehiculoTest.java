package com.giapp.backend.modelo;

import com.giapp.backend.modelo.enums.TipoVehiculo;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

// La comparación de matrículas de Vehiculo.tieneMatricula() (H7)
class VehiculoTest {

    private final Vehiculo coche = new Vehiculo("CR 3450 X", "Peugeot", "306", TipoVehiculo.COCHE, null);

    @Test
    @DisplayName("Es la misma matrícula sin espacios, con guiones o en minúsculas")
    void mismaMatriculaConOtroFormato() {
        assertTrue(coche.tieneMatricula("CR 3450 X"));
        assertTrue(coche.tieneMatricula("CR3450X"));
        assertTrue(coche.tieneMatricula("cr-3450-x"));
        assertTrue(coche.tieneMatricula("  CR  3450   X "));
    }

    @Test
    @DisplayName("Otra matrícula no es la misma aunque se parezca")
    void otraMatricula() {
        assertFalse(coche.tieneMatricula("CR 3450 Y"));
        assertFalse(coche.tieneMatricula("CR 34500 X"));
    }
}
