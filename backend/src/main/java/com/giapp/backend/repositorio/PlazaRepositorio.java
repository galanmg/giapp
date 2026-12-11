package com.giapp.backend.repositorio;

import com.giapp.backend.modelo.Aparcamiento;
import com.giapp.backend.modelo.Planta;
import com.giapp.backend.modelo.Plaza;
import com.giapp.backend.modelo.Usuario;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;

import java.util.Collection;
import java.util.List;
import java.util.Optional;

public interface PlazaRepositorio extends JpaRepository<Plaza, Long> {

    // El número de una plaza es único dentro de su planta
    boolean existsByPlantaAndNumero(Planta planta, String numero);

    boolean existsByPlantaAndNumeroAndIdNot(Planta planta, String numero, Long id);

    List<Plaza> findByPlantaOrderByNumeroAsc(Planta planta);

    List<Plaza> findByPlantaAparcamientoOrderByPlantaNivelAscNumeroAsc(Aparcamiento aparcamiento);

    // Todas las plazas de los aparcamientos de un gestor
    List<Plaza> findByPlantaAparcamientoGestorOrderByPlantaAparcamientoIdAscPlantaNivelAscNumeroAsc(
            Usuario gestor);

    boolean existsByPlanta(Planta planta);

    // Para el alta en lote: cuáles de esos números ya existen en la planta
    List<Plaza> findByPlantaAndNumeroIn(Planta planta, Collection<String> numeros);

    // La plaza con su fila bloqueada hasta el final de la transacción (SELECT ... FOR UPDATE).
    // Dos altas a la vez en la misma plaza esperan una a la otra, en vez de comprobar la
    // capacidad a la vez y pasar las dos (RNF-13).
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    Optional<Plaza> findBloqueadaById(Long id);
}
