package com.giapp.backend.repositorio;

import com.giapp.backend.modelo.Usuario;
import com.giapp.backend.modelo.Vehiculo;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;

import java.util.List;
import java.util.Optional;

public interface VehiculoRepositorio extends JpaRepository<Vehiculo, Long> {

    List<Vehiculo> findByPropietarioOrderByMatriculaAsc(Usuario propietario);

    // El vehículo con su fila bloqueada hasta el final de la transacción: dos altas a la
    // vez con el mismo vehículo esperan una a la otra (H3)
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    Optional<Vehiculo> findBloqueadoById(Long id);
}
