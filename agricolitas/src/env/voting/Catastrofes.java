package voting;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Random;
import java.util.function.Predicate;

import cartago.Artifact;
import cartago.ArtifactId;
import cartago.CartagoEnvironment;
import cartago.INTERNAL_OPERATION;
import cartago.OPERATION;
import cartago.Workspace;
import jason.asSyntax.ASSyntax;
import jason.asSyntax.ListTerm;
import jason.asSyntax.parser.ParseException;

/**
 * Artefacto CArtAgO que implementa un protocolo de votacion con umbrales
 * (inspirado en VotingMachine) para desencadenar catastrofes sobre los
 * artefactos disponibles del entorno agricola.
 *
 * Umbrales sobre la media entera de los votos (0..100):
 *  - 0  .. 19 : ninguna
 *  - 20 .. 39 : sequia_extrema
 *  - 40 .. 59 : plaga_gamusinos
 *  - 60 .. 79 : tormenta_electrica
 *  - 80 .. 100: meteorito
 */
public class Catastrofes extends Artifact {

  private final Random rnd = new Random();
  private List<String> voters = new ArrayList<>();
  private List<Integer> votes = new ArrayList<>();
  private List<Integer> options = new ArrayList<>();
  private int timeout;
  private int ronda;

  public void init() {
    this.ronda = 0;
    defineObsProperty("status", "closed");
    defineObsProperty("ronda", 0);
    defineObsProperty("result", 0);
    defineObsProperty("catastrofe", "ninguna");
    defineObsProperty("objetivo_catastrofe", "ninguno");
  }

  @OPERATION
  public void open(Object[] options, Object[] voters, int timeout) {
    if ("open".equals(getObsProperty("status").stringValue())) {
      failed("Ya hay una votacion de catastrofes abierta");
      return;
    }
    if (options == null || options.length == 0) {
      failed("Se necesita al menos una opcion de voto");
      return;
    }
    if (voters == null || voters.length == 0) {
      failed("Se necesita al menos un agente votante en el censo");
      return;
    }
    if (timeout <= 0) {
      failed("El timeout debe ser positivo");
      return;
    }

    this.voters = new ArrayList<>();
    this.votes = new ArrayList<>();
    this.options = new ArrayList<>();

    for (Object v : voters) {
      String nombre = v.toString();
      if (!this.voters.contains(nombre)) {
        this.voters.add(nombre);
      }
    }

    for (Object o : options) {
      this.options.add(((Number) o).intValue());
    }

    this.ronda++;
    this.timeout = timeout;

    ListTerm optionTerms = createOptionTermsList(options);
    if (hasObsProperty("options")) {
      getObsProperty("options").updateValue(optionTerms);
    } else {
      defineObsProperty("options", optionTerms);
    }

    if (hasObsProperty("timeout")) {
      getObsProperty("timeout").updateValue(this.timeout);
    } else {
      defineObsProperty("timeout", this.timeout);
    }

    getObsProperty("ronda").updateValue(this.ronda);
    getObsProperty("status").updateValue("open");

    log("Votacion de catastrofes ronda " + this.ronda + " abierta para " + this.voters);
    execInternalOp("countdown", this.ronda);
  }

  @OPERATION
  public void vote(int vote) {
    if (!"open".equals(getObsProperty("status").stringValue())) {
      failed("La votacion de catastrofes esta cerrada!");
      return;
    }
    if (!options.contains(vote)) {
      failed("Opcion de voto no valida: " + vote);
      return;
    }

    String votante = getCurrentOpAgentId().getAgentName();
    if (voters.remove(votante)) {
      votes.add(vote);
      log("Voto recibido en ronda " + ronda + " de " + votante + ": " + vote);
      if (voters.isEmpty()) {
        log("Todos los agentes han votado en la ronda " + ronda + ". Cerrando votacion.");
        cerrarRonda();
      }
    } else {
      failed("El agente " + votante + " ya ha votado o no esta en el censo!");
    }
  }

  @OPERATION
  public void close() {
    if (!"open".equals(getObsProperty("status").stringValue())) {
      return;
    }
    cerrarRonda();
  }

  @INTERNAL_OPERATION
  private void countdown(int rondaEsperada) {
    await_time(timeout);
    if (rondaEsperada == this.ronda && "open".equals(getObsProperty("status").stringValue())) {
      log("Timeout alcanzado en ronda " + rondaEsperada + ". Cerrando votacion.");
      cerrarRonda();
    }
  }

  private void cerrarRonda() {
    if (!"open".equals(getObsProperty("status").stringValue())) {
      return;
    }

    int media = computeResult();
    String catastrofe = clasificarPorUmbral(media);
    String objetivo = aplicarConsecuenciaEntorno(catastrofe);

    getObsProperty("result").updateValue(media);
    getObsProperty("catastrofe").updateValue(catastrofe);
    getObsProperty("objetivo_catastrofe").updateValue(objetivo);
    getObsProperty("status").updateValue("closed");

    log("Ronda " + ronda + " cerrada -> media=" + media
        + ", catastrofe=" + catastrofe + ", objetivo=" + objetivo);
    signal("catastrofe_ocurrida", ronda, catastrofe, media, objetivo);
  }

  private int computeResult() {
    if (votes.isEmpty()) {
      log("No se recibieron votos en ronda " + ronda + "; media=0.");
      return 0;
    }
    double avg = votes.stream().mapToInt(Integer::intValue).average().orElse(0.0);
    return Math.max(0, Math.min(100, (int) Math.round(avg)));
  }

  private String clasificarPorUmbral(int media) {
    if (media < 20) {
      return "ninguna";
    } else if (media < 40) {
      return "sequia_extrema";
    } else if (media < 60) {
      return "plaga_gamusinos";
    } else if (media < 80) {
      return "tormenta_electrica";
    } else {
      return "meteorito";
    }
  }

  private String aplicarConsecuenciaEntorno(String catastrofe) {
    switch (catastrofe) {
      case "sequia_extrema": {
        ArtifactId parcela = elegirAleatorio(descubrirPorTipo(t -> t.equals("devices.Parcela")));
        if (parcela == null) {
          log("Sin parcelas disponibles para aplicar sequia_extrema.");
          return "ninguno";
        }
        ArtifactId estacion = buscarEstacionAsociada(parcela.getName());
        if (estacion != null) {
          invocarLinkSeguro(estacion, "inyectarEventoClimatico", 40, 1025, 15, 0, 10);
        }
        invocarLinkSeguro(parcela, "aplicarSequia");
        return parcela.getName();
      }
      case "plaga_gamusinos": {
        ArtifactId parcela = elegirAleatorio(descubrirPorTipo(t -> t.equals("devices.Parcela")));
        if (parcela == null) {
          log("Sin parcelas disponibles para aplicar plaga_gamusinos.");
          return "ninguno";
        }
        invocarLinkSeguro(parcela, "afectarPorPlaga", "Afectada por plaga de gamusinos");
        return parcela.getName();
      }
      case "tormenta_electrica": {
        ArtifactId estacion = elegirAleatorio(descubrirPorTipo(t -> t.equals("devices.EstacionMeteorologica")));
        if (estacion != null) {
          invocarLinkSeguro(estacion, "inyectarEventoClimatico", 12, 982, 95, 50, 98);
        }
        ArtifactId maquina = elegirAleatorio(descubrirPorTipo(t -> t.startsWith("maquinaria.")));
        if (maquina == null) {
          log("Sin maquinaria disponible para aplicar tormenta_electrica.");
          return estacion != null ? estacion.getName() : "ninguno";
        }
        invocarLinkSeguro(maquina, "provocarAveria");
        return maquina.getName();
      }
      case "meteorito": {
        ArtifactId parcela = elegirAleatorio(descubrirPorTipo(t -> t.equals("devices.Parcela")));
        if (parcela == null) {
          log("Sin parcelas disponibles para aplicar meteorito.");
          return "ninguno";
        }
        invocarLinkSeguro(parcela, "reiniciarProduccion", "Impacto de meteorito");
        return parcela.getName();
      }
      default:
        return "ninguno";
    }
  }

  private List<ArtifactId> descubrirPorTipo(Predicate<String> filtroTipo) {
    List<ArtifactId> resultado = new ArrayList<>();
    try {
      Workspace ws = CartagoEnvironment.getInstance()
          .resolveWSP(getId().getWorkspaceId().getFullName())
          .getWorkspace();
      ArtifactId[] artefactos = ws.getArtifactIdList();
      if (artefactos == null) {
        return resultado;
      }
      Arrays.sort(artefactos, (a, b) -> a.getName().compareTo(b.getName()));
      for (ArtifactId aid : artefactos) {
        if (aid != null && aid.getArtifactType() != null && filtroTipo.test(aid.getArtifactType())) {
          resultado.add(aid);
        }
      }
    } catch (Exception e) {
      log("No se pudieron descubrir artefactos en workspace: " + e.getMessage());
    }
    return resultado;
  }

  private ArtifactId buscarEstacionAsociada(String nombreParcela) {
    List<ArtifactId> estaciones = descubrirPorTipo(t -> t.equals("devices.EstacionMeteorologica"));
    if (estaciones.isEmpty()) {
      return null;
    }
    if (nombreParcela.startsWith("parcela")) {
      String esperada = "estacion" + nombreParcela.substring("parcela".length());
      for (ArtifactId est : estaciones) {
        if (esperada.equals(est.getName())) {
          return est;
        }
      }
    }
    return elegirAleatorio(estaciones);
  }

  private ArtifactId elegirAleatorio(List<ArtifactId> candidatos) {
    if (candidatos == null || candidatos.isEmpty()) {
      return null;
    }
    if (candidatos.size() == 1) {
      return candidatos.get(0);
    }
    return candidatos.get(rnd.nextInt(candidatos.size()));
  }

  private void invocarLinkSeguro(ArtifactId destino, String op, Object... params) {
    try {
      execLinkedOp(destino, op, params);
    } catch (Exception e) {
      log("No se pudo ejecutar @" + op + " sobre " + destino.getName() + ": " + e.getMessage());
    }
  }

  private ListTerm createOptionTermsList(Object[] opts) {
    ListTerm optionTerms = ASSyntax.createList();
    for (Object o : opts) {
      try {
        optionTerms.add(ASSyntax.parseTerm(o.toString()));
      } catch (ParseException e) {
        log(e.getMessage());
      }
    }
    return optionTerms;
  }
}
