package com.giapp.backend.repositorio;

import com.giapp.backend.modelo.CambioPlaza;
import com.giapp.backend.modelo.Contrato;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface CambioPlazaRepositorio extends JpaRepository<CambioPlaza, Long> {

    // Del más antiguo al más reciente. Por id, porque puede haber dos cambios el mismo día
    List<CambioPlaza> findByContratoOrderByIdAsc(Contrato contrato);
}
