package com.giapp.backend.servicio;

import com.giapp.backend.dto.CambioPlazaRespuesta;
import com.giapp.backend.dto.ContratoFinalizarPeticion;
import com.giapp.backend.dto.ContratoPeticion;
import com.giapp.backend.dto.ContratoRespuesta;
import com.giapp.backend.modelo.Aparcamiento;
import com.giapp.backend.modelo.Contrato;
import com.giapp.backend.modelo.ClienteAparcamiento;
import com.giapp.backend.modelo.Planta;
import com.giapp.backend.modelo.Plaza;
import com.giapp.backend.modelo.Usuario;
import com.giapp.backend.modelo.Vehiculo;
import com.giapp.backend.modelo.enums.EstadoContrato;
import com.giapp.backend.modelo.enums.Periodicidad;
import com.giapp.backend.modelo.enums.Rol;
import com.giapp.backend.modelo.enums.TipoVehiculo;
import com.giapp.backend.repositorio.AparcamientoRepositorio;
import com.giapp.backend.repositorio.ClienteAparcamientoRepositorio;
import com.giapp.backend.repositorio.ContratoRepositorio;
import com.giapp.backend.repositorio.PlantaRepositorio;
import com.giapp.backend.repositorio.PlazaRepositorio;
import com.giapp.backend.repositorio.ReciboRepositorio;
import com.giapp.backend.repositorio.UsuarioRepositorio;
import com.giapp.backend.repositorio.VehiculoRepositorio;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.HttpStatus;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.TestConstructor;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import java.util.concurrent.Callable;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

// Reglas de los contratos que necesitan una base de datos real: el bloqueo de la plaza
// con dos altas simultáneas (H2, RNF-13) y un solo contrato activo por vehículo (H3).
// Corre contra giapp_test (perfil de pruebas). Cada prueba crea su propio aparcamiento.
@SpringBootTest
@ActiveProfiles("test")
// Inyección por constructor, como en el resto del código, sin @Autowired
@TestConstructor(autowireMode = TestConstructor.AutowireMode.ALL)
class ContratoServicioIntegracionTest {

    // En las pruebas se pasa el precio, para no depender de las tarifas
    private static final BigDecimal PRECIO = new BigDecimal("25.00");

    private final ContratoServicio contratoServicio;
    private final ContratoRepositorio contratoRepositorio;
    private final UsuarioRepositorio usuarioRepositorio;
    private final AparcamientoRepositorio aparcamientoRepositorio;
    private final PlantaRepositorio plantaRepositorio;
    private final PlazaRepositorio plazaRepositorio;
    private final ClienteAparcamientoRepositorio clienteAparcamientoRepositorio;
    private final VehiculoRepositorio vehiculoRepositorio;
    private final ReciboServicio reciboServicio;
    private final ReciboRepositorio reciboRepositorio;

    ContratoServicioIntegracionTest(ContratoServicio contratoServicio, ContratoRepositorio contratoRepositorio,
                                    UsuarioRepositorio usuarioRepositorio,
                                    AparcamientoRepositorio aparcamientoRepositorio,
                                    PlantaRepositorio plantaRepositorio, PlazaRepositorio plazaRepositorio,
                                    ClienteAparcamientoRepositorio clienteAparcamientoRepositorio,
                                    VehiculoRepositorio vehiculoRepositorio,
                                    ReciboServicio reciboServicio, ReciboRepositorio reciboRepositorio) {
        this.contratoServicio = contratoServicio;
        this.contratoRepositorio = contratoRepositorio;
        this.usuarioRepositorio = usuarioRepositorio;
        this.aparcamientoRepositorio = aparcamientoRepositorio;
        this.plantaRepositorio = plantaRepositorio;
        this.plazaRepositorio = plazaRepositorio;
        this.clienteAparcamientoRepositorio = clienteAparcamientoRepositorio;
        this.vehiculoRepositorio = vehiculoRepositorio;
        this.reciboServicio = reciboServicio;
        this.reciboRepositorio = reciboRepositorio;
    }
    // Lo que crea cada prueba
    private record Escenario(Usuario gestor, Planta planta, Usuario clienteA, Usuario clienteB,
                             Vehiculo motoA, Vehiculo motoB) {
    }

    @AfterEach
    void limpiarAutenticacion() {
        SecurityContextHolder.clearContext();
    }

    @Test
    @DisplayName("Dos altas simultáneas en una plaza de una moto: solo una se guarda (H2)")
    void dosAltasSimultaneasNoSuperanLaCapacidad() throws Exception {
        Escenario e = crearEscenario();
        ExecutorService hilos = Executors.newFixedThreadPool(2);

        try {
            // Varias rondas, porque una carrera puede no darse en un solo intento
            for (int ronda = 0; ronda < 5; ronda++) {
                Plaza plaza = plazaRepositorio.save(new Plaza("R-" + ronda, 1, false, e.planta()));
                CountDownLatch salida = new CountDownLatch(1);

                Future<HttpStatus> altaA = hilos.submit(alta(e, salida, e.clienteA(), e.motoA(), plaza));
                Future<HttpStatus> altaB = hilos.submit(alta(e, salida, e.clienteB(), e.motoB(), plaza));
                salida.countDown();

                List<HttpStatus> resultados = List.of(altaA.get(), altaB.get());

                assertEquals(1, resultados.stream().filter(HttpStatus.CREATED::equals).count(),
                        "ronda " + ronda + ": una de las dos altas tiene que guardarse");
                assertEquals(1, resultados.stream().filter(HttpStatus.CONFLICT::equals).count(),
                        "ronda " + ronda + ": la otra tiene que dar 409 por capacidad");
                assertEquals(1, contratoRepositorio.findByPlazaAndEstado(plaza, EstadoContrato.ACTIVO).size(),
                        "ronda " + ronda + ": en la plaza solo puede haber un contrato activo");

                // Libera las motos para la ronda siguiente
                finalizarActivosDe(e, plaza);
            }
        } finally {
            hilos.shutdownNow();
        }
    }

    @Test
    @DisplayName("El mismo vehículo en dos plazas a la vez: solo se guarda un contrato (H3)")
    void mismoVehiculoEnDosPlazasALaVez() throws Exception {
        Escenario e = crearEscenario();
        ExecutorService hilos = Executors.newFixedThreadPool(2);

        try {
            for (int ronda = 0; ronda < 5; ronda++) {
                Plaza una = plazaRepositorio.save(new Plaza("D-" + ronda + "a", 2, true, e.planta()));
                Plaza otra = plazaRepositorio.save(new Plaza("D-" + ronda + "b", 2, true, e.planta()));
                CountDownLatch salida = new CountDownLatch(1);

                Future<HttpStatus> altaA = hilos.submit(alta(e, salida, e.clienteA(), e.motoA(), una));
                Future<HttpStatus> altaB = hilos.submit(alta(e, salida, e.clienteA(), e.motoA(), otra));
                salida.countDown();

                List<HttpStatus> resultados = List.of(altaA.get(), altaB.get());

                assertEquals(1, resultados.stream().filter(HttpStatus.CREATED::equals).count(),
                        "ronda " + ronda + ": solo una de las dos altas puede guardarse");
                assertEquals(1, resultados.stream().filter(HttpStatus.CONFLICT::equals).count(),
                        "ronda " + ronda + ": la otra tiene que dar 409");

                finalizarActivosDe(e, una);
                finalizarActivosDe(e, otra);
            }
        } finally {
            hilos.shutdownNow();
        }
    }

    @Test
    @DisplayName("Un vehículo con un contrato activo no puede tener otro en otra plaza (H3)")
    void unVehiculoSoloTieneUnContratoActivo() {
        Escenario e = crearEscenario();
        Plaza primera = plazaRepositorio.save(new Plaza("V-1", 2, true, e.planta()));
        Plaza segunda = plazaRepositorio.save(new Plaza("V-2", 2, true, e.planta()));
        autenticar(e.gestor());

        contratoServicio.crear(peticion(e.clienteA(), e.motoA(), primera));

        ResponseStatusException error = assertThrows(ResponseStatusException.class,
                () -> contratoServicio.crear(peticion(e.clienteA(), e.motoA(), segunda)));
        assertEquals(HttpStatus.CONFLICT, error.getStatusCode());
        assertEquals(0, contratoRepositorio.findByPlazaAndEstado(segunda, EstadoContrato.ACTIVO).size());
    }

    @Test
    @DisplayName("Si el contrato del vehículo ya está finalizado, puede tener uno nuevo (H3)")
    void trasFinalizarElVehiculoPuedeTenerOtroContrato() {
        Escenario e = crearEscenario();
        Plaza primera = plazaRepositorio.save(new Plaza("F-1", 2, true, e.planta()));
        Plaza segunda = plazaRepositorio.save(new Plaza("F-2", 2, true, e.planta()));
        autenticar(e.gestor());

        ContratoRespuesta anterior = contratoServicio.crear(peticion(e.clienteA(), e.motoA(), primera));
        contratoServicio.finalizar(anterior.id(),
                new ContratoFinalizarPeticion(LocalDate.now(), EstadoContrato.FINALIZADO));

        ContratoRespuesta nuevo = contratoServicio.crear(peticion(e.clienteA(), e.motoA(), segunda));
        assertEquals("ACTIVO", nuevo.estado());
    }

    @Test
    @DisplayName("Un alta con entrada pasada emite todos sus periodos y generar no los repite (H1, H13)")
    void altaConEntradaPasadaYGenerarSinRepetir() {
        Escenario e = crearEscenario();
        Plaza plaza = plazaRepositorio.save(new Plaza("G-1", 2, true, e.planta()));
        autenticar(e.gestor());

        // Relativo a hoy, para que la prueba no caduque: entrada hace cinco meses
        LocalDate hoy = LocalDate.now();
        LocalDate entrada = hoy.minusMonths(5).withDayOfMonth(15);
        ContratoRespuesta respuesta = contratoServicio.crear(new ContratoPeticion(
                entrada, Periodicidad.MENSUAL, PRECIO, e.clienteA().getId(), plaza.getId(), e.motoA().getId(), null));
        Contrato contrato = contratoRepositorio.findById(respuesta.id()).orElseThrow();

        int esperados = CalculadoraPeriodos.periodosHasta(
                hoy, Periodicidad.MENSUAL, CalculadoraPeriodos.inicioFacturacion(entrada)).size();
        assertEquals(esperados, reciboRepositorio.buscarPeriodosFacturados(List.of(contrato)).size(),
                "al dar de alta se emiten todos los periodos que ya han empezado");

        assertEquals(0, reciboServicio.procesarDeGestor(hoy).recibosCreados(),
                "generar después no crea ninguno");
        assertEquals(esperados, reciboRepositorio.buscarPeriodosFacturados(List.of(contrato)).size());
    }

    @Test
    @DisplayName("Cada cambio de plaza queda en el histórico, en orden, y solo lo ve su titular (RF-24)")
    void historicoDeCambiosDePlaza() {
        Escenario e = crearEscenario();
        Plaza primera = plazaRepositorio.save(new Plaza("H-1", 2, true, e.planta()));
        Plaza segunda = plazaRepositorio.save(new Plaza("H-2", 2, true, e.planta()));
        Plaza tercera = plazaRepositorio.save(new Plaza("H-3", 2, true, e.planta()));
        autenticar(e.gestor());

        ContratoRespuesta contrato = contratoServicio.crear(peticion(e.clienteA(), e.motoA(), primera));
        assertEquals(0, contratoServicio.listarCambiosPlaza(contrato.id()).size(),
                "un contrato recién creado no tiene cambios");

        contratoServicio.cambiarPlaza(contrato.id(), segunda.getId());
        contratoServicio.cambiarPlaza(contrato.id(), tercera.getId());

        List<CambioPlazaRespuesta> cambios = contratoServicio.listarCambiosPlaza(contrato.id());
        assertEquals(2, cambios.size());
        assertEquals("H-1", cambios.get(0).plazaAnterior());
        assertEquals("H-2", cambios.get(0).plazaNueva());
        assertEquals("H-2", cambios.get(1).plazaAnterior());
        assertEquals("H-3", cambios.get(1).plazaNueva());
        assertEquals(LocalDate.now(), cambios.get(1).fecha());

        // El titular ve su histórico; otro cliente del mismo aparcamiento, no
        autenticar(e.clienteA());
        assertEquals(2, contratoServicio.listarCambiosPlazaPropios(contrato.id()).size());

        autenticar(e.clienteB());
        ResponseStatusException error = assertThrows(ResponseStatusException.class,
                () -> contratoServicio.listarCambiosPlazaPropios(contrato.id()));
        assertEquals(HttpStatus.FORBIDDEN, error.getStatusCode());
    }

    // ---- Preparación ----

    private Escenario crearEscenario() {
        // Sufijo único: las pruebas comparten la base de datos durante la ejecución
        String id = UUID.randomUUID().toString().substring(0, 8);

        Usuario gestor = usuarioRepositorio.save(
                new Usuario("Gestor", "Prueba", "gestor-" + id + "@prueba.es", "x", null, Rol.GESTOR));
        Aparcamiento aparcamiento = aparcamientoRepositorio.save(
                new Aparcamiento("Aparcamiento " + id, "Calle de prueba 1", "Toledo", gestor));
        Planta planta = plantaRepositorio.save(new Planta("P-" + id, 0, aparcamiento));

        Usuario clienteA = cliente("a-" + id, aparcamiento);
        Usuario clienteB = cliente("b-" + id, aparcamiento);
        Vehiculo motoA = vehiculoRepositorio.save(
                new Vehiculo("MA-" + id, "Honda", "PCX", TipoVehiculo.MOTO, clienteA));
        Vehiculo motoB = vehiculoRepositorio.save(
                new Vehiculo("MB-" + id, "Yamaha", "NMAX", TipoVehiculo.MOTO, clienteB));

        return new Escenario(gestor, planta, clienteA, clienteB, motoA, motoB);
    }

    private Usuario cliente(String id, Aparcamiento aparcamiento) {
        Usuario cliente = usuarioRepositorio.save(
                new Usuario("Cliente", id, "cliente-" + id + "@prueba.es", "x", null, Rol.CLIENTE));
        clienteAparcamientoRepositorio.save(new ClienteAparcamiento(cliente, aparcamiento, LocalDate.now()));
        return cliente;
    }

    // El servicio lee el usuario autenticado de Spring Security, que es de cada hilo
    private void autenticar(Usuario usuario) {
        SecurityContextHolder.getContext().setAuthentication(new UsernamePasswordAuthenticationToken(
                usuario.getEmail(), null, List.of(new SimpleGrantedAuthority("ROLE_" + usuario.getRol()))));
    }

    private ContratoPeticion peticion(Usuario titular, Vehiculo vehiculo, Plaza plaza) {
        return new ContratoPeticion(LocalDate.now(), Periodicidad.MENSUAL, PRECIO,
                titular.getId(), plaza.getId(), vehiculo.getId(), null);
    }

    // Un alta en su propio hilo, que espera a la señal de salida para empezar a la vez que
    // la otra. Devuelve 201 si se guarda, o el código del error.
    private Callable<HttpStatus> alta(Escenario e, CountDownLatch salida, Usuario titular,
                                      Vehiculo vehiculo, Plaza plaza) {
        return () -> {
            autenticar(e.gestor());
            try {
                salida.await();
                contratoServicio.crear(peticion(titular, vehiculo, plaza));
                return HttpStatus.CREATED;
            } catch (ResponseStatusException error) {
                return HttpStatus.valueOf(error.getStatusCode().value());
            } finally {
                SecurityContextHolder.clearContext();
            }
        };
    }

    private void finalizarActivosDe(Escenario e, Plaza plaza) {
        autenticar(e.gestor());
        for (var contrato : contratoRepositorio.findByPlazaAndEstado(plaza, EstadoContrato.ACTIVO)) {
            contratoServicio.finalizar(contrato.getId(),
                    new ContratoFinalizarPeticion(LocalDate.now(), EstadoContrato.FINALIZADO));
        }
        SecurityContextHolder.clearContext();
    }
}
