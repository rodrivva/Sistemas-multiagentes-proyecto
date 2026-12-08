package devices;

import java.util.Random;

import cartago.Artifact;
import cartago.INTERNAL_OPERATION;
import cartago.OPERATION;
import cartago.LINK;
import cartago.OpFeedbackParam;


public class EstacionMeteorologica extends Artifact {
  private static final double PROBABILIDAD_LLUVIA = 0.01;
  private static final int[] EPISODIO_LLUVIA = {1, 2, 1, 0};
  private final Random rnd = new Random();
  private int faseLluvia = EPISODIO_LLUVIA.length;
  private final Sensor temperatura = new Sensor(18, 26, 20, -1);
  private final Sensor presion = new Sensor(1000, 1025, 1013, -1);
  private final Sensor viento = new Sensor(5, 20, 10, 1);
  private final Sensor humedad = new Sensor(55, 70, 60, 1);

  // Cada sensor conserva su posición y sentido mientras la estación está apagada.
  private final class Sensor {
    final int minimo, maximo;
    int valor, sentido;

    Sensor(int minimo, int maximo, int valor, int sentido) {
      this.minimo = minimo;
      this.maximo = maximo;
      this.valor = minimo + rnd.nextInt(maximo - minimo + 1);
      this.sentido = rnd.nextBoolean() ? 1 : -1;
    }

    int avanzar() {
      if (valor == minimo) sentido = 1;
      if (valor == maximo) sentido = -1;
      valor += sentido;
      return valor;
    }
  }

  private long numeroMuestra;
  private long sesion;
  private double lluviaAcumulada;

  public void init() {
    defineObsProperty("estado_estacion", sesion, "inactiva");
    defineObsProperty("status", "inactiva");   
    defineObsProperty("temperatura", (double) temperatura.valor);
    defineObsProperty("presion", (double) presion.valor);
    defineObsProperty("viento", (double) viento.valor);
    defineObsProperty("lluvia", 0.0);
    defineObsProperty("humedad", (double) humedad.valor);
    defineObsProperty("medicion", temperatura.valor, (double) presion.valor,
        (double) viento.valor, 0.0, humedad.valor);
  }

  @OPERATION
  public void activar(int intervalo) {
    if (getObsProperty("status").stringValue().equals("activa")) {
      failed("La estacion ya esta activa");
      return; //Hay q montarla
    }
    if (intervalo <= 0) { //Cada cuanto comprueba las cosas
      failed("El intervalo debe ser positivo");
      return;
    }
    getObsProperty("status").updateValue("activa");
    getObsProperty("estado_estacion").updateValues(++sesion, "activa");
    execInternalOp("ciclo", sesion, intervalo);
  }

  @OPERATION
  public void desactivar() {
    getObsProperty("estado_estacion").updateValues(++sesion, "inactiva");
    getObsProperty("status").updateValue("inactiva");
    if (hasObsProperty("medicion")) removeObsProperty("medicion");
  }

  // Hecho por Chema: lectura directa para las parcelas, independiente del supervisor.
  // El acumulado permite recuperar lluvia entre consultas sin contarla dos veces.
  @LINK
  public void consultarClima(OpFeedbackParam<Object[]> datos) {
    datos.set(new Object[] {
        getObsProperty("status").stringValue(),
        getObsProperty("temperatura").doubleValue(),
        getObsProperty("presion").doubleValue(),
        getObsProperty("viento").doubleValue(),
        getObsProperty("lluvia").doubleValue(),
        getObsProperty("humedad").doubleValue(), lluviaAcumulada, sesion
    });
  }
  //Hecho por Chema
  // El número cambia incluso con dos porcentajes iguales. La sesión identifica
  // la activación de la estación durante la que la parcela tomó la lectura.
  @LINK
  public void publicarSuelo(String id, long sesionLectura, double humedad) {
    if (sesionLectura != sesion) return;
    var anterior = getObsPropertyByTemplate("humedad_suelo", id, null, null, null);
    if (anterior == null) {
      defineObsProperty("humedad_suelo", id, humedad, sesion, ++numeroMuestra);
    } else {
      anterior.updateValues(id, humedad, sesion, ++numeroMuestra);
    }
  }

  // Mide cada "intervalo" ms mientras la estacion este activa
  @INTERNAL_OPERATION
  private void ciclo(long turno, int intervalo) {
    while (turno == sesion) {
      await_time(intervalo);
      if (turno == sesion) medir();
    }
  }

  // Sólo se sortea el inicio del episodio durante un intervalo seco.
  private int siguienteLluvia() {
    if (faseLluvia == EPISODIO_LLUVIA.length) {
      if (rnd.nextDouble() >= PROBABILIDAD_LLUVIA) return 0;
      faseLluvia = 0;
    }
    return EPISODIO_LLUVIA[faseLluvia++];
  }

  private void medir() {
    int t = temperatura.avanzar();
    int p = presion.avanzar();
    int v = viento.avanzar();
    int ll = siguienteLluvia();
    int h = humedad.avanzar();

    lluviaAcumulada += ll;
    if (hasObsProperty("muestra_clima")) {
      getObsProperty("muestra_clima").updateValues(sesion, ++numeroMuestra, t, p, v, ll, h);
    } else {
      defineObsProperty("muestra_clima", sesion, ++numeroMuestra, t, p, v, ll, h);
    }
    getObsProperty("temperatura").updateValue(t);
    getObsProperty("presion").updateValue(p);
    getObsProperty("viento").updateValue(v);
    getObsProperty("lluvia").updateValue(ll);
    getObsProperty("humedad").updateValue(h);
    //hecho por Chema
    // Tras reactivar la estación, la primera lectura restablece la medición observable.
    if (hasObsProperty("medicion")) {
      getObsProperty("medicion").updateValues(t, p, v, ll, h);
    } else {
      defineObsProperty("medicion", t, p, v, ll, h);
    }

  }

  // Inyeccion directa de un episodio climatico extremo desde el artefacto Catastrofes
  @LINK
  public void inyectarEventoClimatico(int t, int p, int v, int ll, int h) {
    if (ll > 0) {
      lluviaAcumulada += ll;
    }
    if (hasObsProperty("muestra_clima")) {
      getObsProperty("muestra_clima").updateValues(sesion, ++numeroMuestra, t, p, v, ll, h);
    } else {
      defineObsProperty("muestra_clima", sesion, ++numeroMuestra, t, p, v, ll, h);
    }
    getObsProperty("temperatura").updateValue((double) t);
    getObsProperty("presion").updateValue((double) p);
    getObsProperty("viento").updateValue((double) v);
    getObsProperty("lluvia").updateValue((double) ll);
    getObsProperty("humedad").updateValue((double) h);
    if (hasObsProperty("medicion")) {
      getObsProperty("medicion").updateValues(t, (double) p, (double) v, (double) ll, h);
    } else {
      defineObsProperty("medicion", t, (double) p, (double) v, (double) ll, h);
    }
  }

}


