package devices;

import cartago.ARTIFACT_INFO;
import cartago.Artifact;
import cartago.INTERNAL_OPERATION;
import cartago.LINK;
import cartago.OPERATION;
import cartago.OUTPORT;
import cartago.OperationException;
import cartago.OpFeedbackParam;
import jason.asSemantics.Agent;
import jason.asSemantics.Unifier;
import jason.asSyntax.ASSyntax;
import jason.asSyntax.NumberTerm;
import jason.asSyntax.Term;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.concurrent.ThreadLocalRandom;

/**
 * Parcela de cultivo. Se comunica con su SistemaRiego mediante
 * el outport "riego-port" (hay que enlazarlos con linkArtifacts).
 */
@ARTIFACT_INFO(
  outports = {
    @OUTPORT(name = "riego-port"),
    @OUTPORT(name = "estacion-port")
  }
)

public class Parcela extends Artifact {
  private String id; //id de la parcela
  private Agent ontologia; //ontologia para consultarla (saber rendimiento, valores optimos)
  private double lluviaConsultada; //cantidad de lluvia acumulada en la ultima consulta de la estacion
  // Parámetros de simulación en puntos porcentuales por segundo o por mm.
  private static final double PERDIDA_POR_SEGUNDO = 0.10;
  private static final double RIEGO_POR_SEGUNDO = 0.50;
  private static final double APORTE_POR_MM = 0.50;
  private long instanteSuelo; //ultima actualizacion de humedad del sulo
  private long ultimaMuestra; //ultima muestra de lluvia
  private long ciclo; //que proceso de maduracion llevamos
  private boolean creciendo; //si hay algo en crecimiento
  private boolean afectadaPorPlaga; //hay plaga
  private long ultimaActualizacion; //ultima actualizacion de los cultivos
  private double tiempoFavorableMs; //Cuanto timepo ha acumulado un cultivo para crecer
  private int duracionMs; //tiempo total acumulado para crecer
  private double rendimiento;
  private String unidad; //maiz, trigo...

  public void init(String id, double area) {
    this.id = id;
    // Se consultan las mismas reglas Jason que utiliza el gestor.
    ontologia = new Agent();
    ontologia.initAg();
    try {
      InputStream recurso = getClass().getClassLoader().getResourceAsStream("agt/inc/ontologia_cultivos.asl");
      if (recurso == null) recurso = Files.newInputStream(Path.of("src/agt/inc/ontologia_cultivos.asl"));
      try (InputStream entrada = recurso) {
        ontologia.parseAS(entrada, "ontologia_cultivos.asl");
        ontologia.addInitialBelsInBB();
      }
    } catch (Exception e) {
      failed("No se pudo cargar la ontología: " + e.getMessage());
      return;
    }
    // Rango inicial de los perfiles de cultivo actuales, con extremos incluidos.
    defineObsProperty("humedad_suelo", (double) ThreadLocalRandom.current().nextInt(35, 86));
    instanteSuelo = System.nanoTime();
    execInternalOp("cicloSuelo");
    defineObsProperty("id", id);
    defineObsProperty("area", area);          // m2
    defineObsProperty("regado", false);
    defineObsProperty("arable", true);        // suelo preparado (arado)
    defineObsProperty("cosechable", false);   // cultivo listo para cosechar
    defineObsProperty("cultivable", true);    // el terreno admite cultivo
    defineObsProperty("cultivo", "ninguno");
    defineObsProperty("madurez", 0);
    defineObsProperty("estado_cultivo", "Sin sembrar");
    defineObsProperty("ultima_cosecha", "ninguno", 0.0, "");
  }

  // El suelo conserva el agua entre siembras y evoluciona incluso sin cultivo.
  @INTERNAL_OPERATION
  void cicloSuelo() {
    while (true) {
      await_time(1000);
      consultarAmbiente();
    }
  }

  // Cada parcela lee la estación por su cuenta una vez por segundo.
  // El gestor puede recibir o dejar de recibir mensajes sin detener este ciclo.
  private void consultarAmbiente() {
    try {
      OpFeedbackParam<Object[]> respuesta = new OpFeedbackParam<>();
      execLinkedOp("estacion-port", "consultarClima", respuesta);
      Object[] datos = respuesta.get();
      double acumulado = ((Number) datos[6]).doubleValue();
      actualizarSuelo(Math.max(0, acumulado - lluviaConsultada));
      lluviaConsultada = acumulado;
      // Publicar el suelo tras integrar lluvia y secado, incluso sin cultivo.
      execLinkedOp("estacion-port", "publicarSuelo", id, datos[7], getObsProperty("humedad_suelo").doubleValue());
      String cultivo = getObsProperty("cultivo").stringValue();
      if (cultivo.equals("ninguno") || getObsProperty("cosechable").booleanValue() || afectadaPorPlaga) return;
      Term nombre = ASSyntax.createString(cultivo); //prepara consulta ontologia
      Unifier perfil = new Unifier(); //convierte json
      if (!ontologia.believes(ASSyntax.createLiteral("perfil_cultivo", nombre, //caracteristicas cultivo
          ASSyntax.createVar("D"), ASSyntax.createVar("R"), ASSyntax.createVar("U")), perfil)) return;
      boolean favorables = datos[0].equals("activa") //comprueba que las condiciones son optimas
          && ontologia.believes(ASSyntax.createLiteral("condiciones_idoneas", nombre,
              ASSyntax.createNumber(((Number) datos[1]).doubleValue()),
              ASSyntax.createNumber(((Number) datos[2]).doubleValue()),
              ASSyntax.createNumber(((Number) datos[3]).doubleValue()),
              ASSyntax.createNumber(((Number) datos[4]).doubleValue()),
              ASSyntax.createNumber(((Number) datos[5]).doubleValue()),
              ASSyntax.createNumber(getObsProperty("humedad_suelo").doubleValue())), new Unifier());
      aplicarCondiciones(cultivo, (int) ((NumberTerm) perfil.get("D")).solve(),
          ((NumberTerm) perfil.get("R")).solve(),
          ((jason.asSyntax.StringTerm) perfil.get("U")).getString(), favorables); //aplica las condiciones
    } catch (Exception e) {
      actualizarSuelo(0);
      if (creciendo) {
        avanzar();
        creciendo = false;
        ciclo++;
      }
      log("Consulta meteorológica pendiente: " + e.getMessage());
    }
  }

  //simula humedad del suelo
  private void actualizarSuelo(double lluviaMm) {
    long ahora = System.nanoTime();
    double segundos = (ahora - instanteSuelo) / 1_000_000_000.0;
    instanteSuelo = ahora;
    double riego = getObsProperty("regado").booleanValue() ? RIEGO_POR_SEGUNDO : 0;
    double anterior = getObsProperty("humedad_suelo").doubleValue();
    double saldo = anterior + segundos * (riego - PERDIDA_POR_SEGUNDO);
    double humedad = Math.min(100, Math.max(0, saldo) + lluviaMm * APORTE_POR_MM);
    if (anterior != humedad) getObsProperty("humedad_suelo").updateValue(humedad);
  }

  // El número identifica el intervalo de lluvia y evita contabilizar reenvíos.
  @OPERATION
  public void aplicarLluvia(long muestra, double mm) {
    if (!Double.isFinite(mm) || mm < 0) { failed("Lluvia no válida"); return; }
    if (muestra <= ultimaMuestra) return;
    actualizarSuelo(mm);
    ultimaMuestra = muestra;
  }

  @OPERATION
  public void arar() {
    getObsProperty("arable").updateValue(true);
  }

  // Una reserva cubre el proceso completo. Se valida antes de preparar el suelo,
  // de modo que otros agentes sólo observen el resultado final de arar y sembrar.
  @OPERATION
  public void prepararYSembrar(String cultivo) {
    if (cultivo == null || cultivo.trim().isEmpty() || cultivo.equals("ninguno")) {
      failed("Cultivo no válido");
      return;
    }
    if (!getObsProperty("cultivable").booleanValue()) {
      failed("La parcela no es cultivable");
      return;
    }
    if (!getObsProperty("cultivo").stringValue().equals("ninguno")) {
      failed("La parcela ya tiene cultivo");
      return;
    }
    getObsProperty("arable").updateValue(true);
    sembrar(cultivo);
  }

  @OPERATION
  public void sembrar(String cultivo) {
    if (cultivo == null || cultivo.trim().isEmpty() || cultivo.equals("ninguno")) { failed("Cultivo no válido"); return; }
    if (!getObsProperty("cultivable").booleanValue()) { failed("La parcela no es cultivable"); return; }
    if (!getObsProperty("arable").booleanValue()) { failed("La parcela no esta arada"); return; }
    if (!getObsProperty("cultivo").stringValue().equals("ninguno")) { failed("La parcela ya tiene cultivo"); return; }
    getObsProperty("cultivo").updateValue(cultivo);
    getObsProperty("cosechable").updateValue(false);
    ciclo++;
    creciendo = false;
    duracionMs = 0;
    tiempoFavorableMs = 0;
    getObsProperty("madurez").updateValue(0);
    getObsProperty("estado_cultivo").updateValue("En crecimiento");
  }

  // La consulta interna evalúa el clima y el suelo con las reglas del cultivo.
  @OPERATION
  public void aplicarCondiciones(String cultivo, int tiempoMs, double cantidadPorM2,
                                 String unidadProduccion, boolean idoneas) {
    if (!cultivo.equals(getObsProperty("cultivo").stringValue()) || cultivo.equals("ninguno")
        || getObsProperty("cosechable").booleanValue() || afectadaPorPlaga) return;
    if (tiempoMs <= 0 || !Double.isFinite(cantidadPorM2) || cantidadPorM2 < 0
        || unidadProduccion == null || unidadProduccion.trim().isEmpty()) {
      failed("Se necesita una duración positiva y un rendimiento válido con unidad");
      return;
    }
    if (duracionMs == 0) {
      duracionMs = tiempoMs;
      rendimiento = cantidadPorM2;
      unidad = unidadProduccion;
    }
    if (creciendo == idoneas) return;
    if (creciendo) avanzar();
    creciendo = idoneas;
    ciclo++; // invalida los temporizadores pendientes al pausar o reanudar
    if (creciendo) {
      ultimaActualizacion = System.nanoTime();
      execInternalOp("madurar", ciclo);
    }
  }

  @INTERNAL_OPERATION
  void madurar(long turno) {
    while (turno == ciclo && creciendo) {
      await_time(Math.max(20, Math.min(1000, duracionMs / 100)));
      if (turno == ciclo && creciendo) avanzar();
    }
  }

  private void avanzar() {
    long ahora = System.nanoTime();
    tiempoFavorableMs += (ahora - ultimaActualizacion) / 1_000_000.0;
    ultimaActualizacion = ahora;
    if (tiempoFavorableMs >= duracionMs) {
      marcarCosechable();
    } else {
      int porcentaje = (int) (100 * tiempoFavorableMs / duracionMs);
      if (getObsProperty("madurez").intValue() != porcentaje)
        getObsProperty("madurez").updateValue(porcentaje);
    }
  }

  @OPERATION
  public void marcarCosechable() {
    if (getObsProperty("cultivo").stringValue().equals("ninguno")) { failed("No hay cultivo"); return; }
    if (duracionMs == 0 || tiempoFavorableMs < duracionMs) { failed("El cultivo aún no ha madurado"); return; }
    creciendo = false;
    getObsProperty("madurez").updateValue(100);
    getObsProperty("estado_cultivo").updateValue("Cosechable");
    getObsProperty("cosechable").updateValue(true);
  }

  @OPERATION
  public void cosechar(String cultivoEsperado) {
    if (!getObsProperty("cultivo").stringValue().equals(cultivoEsperado)) {
      failed("El cultivo de la parcela ha cambiado");
      return;
    }
    cosechar();
  }

  @OPERATION
  public void cosechar() {
    if (!getObsProperty("cosechable").booleanValue()) { failed("El cultivo no es cosechable"); return; }
    getObsProperty("ultima_cosecha").updateValues(getObsProperty("cultivo").stringValue(),
        getObsProperty("area").doubleValue() * rendimiento, unidad);
    getObsProperty("estado_cultivo").updateValue("Cosechada");
    getObsProperty("madurez").updateValue(0);
    getObsProperty("cultivo").updateValue("ninguno");
    getObsProperty("cosechable").updateValue(false);
    getObsProperty("arable").updateValue(false); // hay que volver a arar
  }

  //Conectar con sistema riego (operaciones linkeadas) 

  @OPERATION
  public void regar() {
    try {
      execLinkedOp("riego-port", "activar", id);
      actualizarSuelo(0); // Cierra el intervalo con el estado anterior del riego.
      getObsProperty("regado").updateValue(true);
    } catch (OperationException e) {
      failed("No se pudo activar el riego: " + e.getMessage());
    }
  }

  @OPERATION
  public void finRiego() {
    try {
      execLinkedOp("riego-port", "desactivar", id);
      actualizarSuelo(0); // Cierra el intervalo con el estado anterior del riego.
      getObsProperty("regado").updateValue(false);
    } catch (OperationException e) {
      failed("No se pudo desactivar el riego: " + e.getMessage());
    }
  }

  @OPERATION
  public void setCaudalRiego(double caudal) {
    try {
      execLinkedOp("riego-port", "setCaudal", id, caudal);
    } catch (OperationException e) {
      failed("No se pudo cambiar el caudal: " + e.getMessage());
    }
  }

  @OPERATION
  public void setHorarioRiego(String horario) {
    try {
      execLinkedOp("riego-port", "setHorario", id, horario);
    } catch (OperationException e) {
      failed("No se pudo cambiar el horario: " + e.getMessage());
    }
  }

  // Consecuencias de catastrofes (@LINK) y operaciones de recuperacion

  @LINK
  public void reiniciarProduccion(String motivo) {
    afectadaPorPlaga = false;
    creciendo = false;
    ciclo++;
    duracionMs = 0;
    tiempoFavorableMs = 0;
    if (getObsProperty("regado").booleanValue()) {
      try {
        execLinkedOp("riego-port", "desactivar", id);
      } catch (OperationException e) {
        log("No se pudo desactivar el riego al reiniciar parcela " + id + ": " + e.getMessage());
      }
      getObsProperty("regado").updateValue(false);
    }
    getObsProperty("cultivo").updateValue("ninguno");
    getObsProperty("madurez").updateValue(0);
    getObsProperty("cosechable").updateValue(false);
    getObsProperty("arable").updateValue(false);
    getObsProperty("cultivable").updateValue(false);
    getObsProperty("estado_cultivo").updateValue(
        (motivo != null && !motivo.trim().isEmpty()) ? motivo : "Reiniciada por catastrofe");
  }

  @LINK
  public void aplicarSequia() {
    if (getObsProperty("regado").booleanValue()) {
      try {
        execLinkedOp("riego-port", "desactivar", id);
      } catch (OperationException e) {
        log("No se pudo desactivar el riego por sequia en " + id + ": " + e.getMessage());
      }
      getObsProperty("regado").updateValue(false);
    }
    double actual = getObsProperty("humedad_suelo").doubleValue();
    double reducida = Math.max(5.0, actual - 35.0);
    getObsProperty("humedad_suelo").updateValue(reducida);
    if (!getObsProperty("cultivo").stringValue().equals("ninguno") && !afectadaPorPlaga) {
      getObsProperty("estado_cultivo").updateValue("En riesgo por sequia");
    }
  }

  @LINK
  public void afectarPorPlaga(String motivo) {
    afectadaPorPlaga = true;
    if (creciendo) {
      avanzar();
      creciendo = false;
      ciclo++;
    }
    getObsProperty("estado_cultivo").updateValue(
        (motivo != null && !motivo.trim().isEmpty()) ? motivo : "Afectada por plaga de gamusinos");
  }

  @OPERATION
  public void habilitarCultivo() {
    afectadaPorPlaga = false;
    getObsProperty("cultivable").updateValue(true);
    if (getObsProperty("cultivo").stringValue().equals("ninguno")) {
      getObsProperty("estado_cultivo").updateValue("Sin sembrar");
    }
  }

  @OPERATION
  public void recuperarDePlaga() {
    afectadaPorPlaga = false;
    if (getObsProperty("cultivo").stringValue().equals("ninguno")) {
      getObsProperty("estado_cultivo").updateValue("Sin sembrar");
    } else if (getObsProperty("cosechable").booleanValue()) {
      getObsProperty("estado_cultivo").updateValue("Cosechable");
    } else {
      getObsProperty("estado_cultivo").updateValue("En crecimiento");
    }
  }
}
