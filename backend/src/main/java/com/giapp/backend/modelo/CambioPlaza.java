package com.giapp.backend.modelo;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.LocalDate;

/**
 * Histórico de plazas de un contrato (RF-24). Cada cambio de plaza deja una
 * fila con la plaza de la que sale y la plaza a la que va.
 *
 * El contrato sigue guardando solo su plaza actual: este registro no cuenta
 * para la ocupación, que sale siempre de los contratos activos.
 */
@Entity
@Getter
@Setter
@NoArgsConstructor
@Table(name = "cambio_plaza")
public class CambioPlaza {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false)
    private LocalDate fecha;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "contrato_id", foreignKey = @ForeignKey(name = "fk_cambio_plaza_contrato"))
    private Contrato contrato;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "plaza_anterior_id", foreignKey = @ForeignKey(name = "fk_cambio_plaza_plaza_anterior"))
    private Plaza plazaAnterior;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "plaza_nueva_id", foreignKey = @ForeignKey(name = "fk_cambio_plaza_plaza_nueva"))
    private Plaza plazaNueva;

    // Constructor para registrar un cambio (lo usa Contrato.cambiarPlaza)
    public CambioPlaza(Contrato contrato, Plaza plazaAnterior, Plaza plazaNueva, LocalDate fecha) {
        this.contrato = contrato;
        this.plazaAnterior = plazaAnterior;
        this.plazaNueva = plazaNueva;
        this.fecha = fecha;
    }
}
