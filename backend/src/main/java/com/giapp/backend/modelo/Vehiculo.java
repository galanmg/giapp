package com.giapp.backend.modelo;


import com.giapp.backend.modelo.enums.TipoVehiculo;
import jakarta.persistence.*;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.util.Locale;

// La matrícula es única por propietario, no global: un coche vendido puede
// registrarlo su nuevo dueño aunque siga en la cuenta del anterior.
@Entity
@Getter
@Setter
@NoArgsConstructor
@Table(
        name = "vehiculo",
        uniqueConstraints = @UniqueConstraint(
                name = "uk_vehiculo_propietario_matricula",
                columnNames = {"propietario_id", "matricula"})
)
public class Vehiculo {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, length = 15)
    private String matricula;

    @Column(nullable = false, length = 50)
    private String marca;

    @Column(nullable = false, length = 50)
    private String modelo;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private TipoVehiculo tipo;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "propietario_id", foreignKey = @ForeignKey(name = "fk_vehiculo_propietario"))
    private Usuario propietario;

    // Constructor para poder añadir datos de prueba
    public Vehiculo(String matricula, String marca, String modelo, TipoVehiculo tipo, Usuario propietario) {
        this.matricula = matricula;
        this.marca = marca;
        this.modelo = modelo;
        this.tipo = tipo;
        this.propietario = propietario;
    }

    // Dos matrículas son la misma aunque una lleve espacios o guiones y la otra no:
    // «CR 3450 X», «CR3450X» y «cr-3450-x». La matrícula se guarda como se escribe.
    public boolean tieneMatricula(String otra) {
        return clave(matricula).equals(clave(otra));
    }

    private static String clave(String matricula) {
        return matricula.replaceAll("[\\s-]", "").toUpperCase(Locale.ROOT);
    }
}
