package com.giapp.backend.dto;

// Lo que ve un gestor al buscar a un usuario por su email exacto (RF-55): lo justo para
// confirmar que es la persona y vincularla. El resto de sus datos (teléfono incluido)
// solo los ve cuando ya es cliente de uno de sus aparcamientos.
public record ClienteEncontradoRespuesta(
        Long id,
        String nombre,
        String apellidos
) {
}
