package devices;

import java.util.Random;

import cartago.Artifact;
import cartago.INTERNAL_OPERATION;
import cartago.OPERATION;


public class EstacionMeteorologica extends Artifact {
  private final Random rnd = new Random();
  private long sesion;

  public void init() {
    defineObsProperty("status", "inactiva");   
    defineObsProperty("temperatura", 20.0);    
    defineObsProperty("presion", 1013.0);      
    defineObsProperty("viento", 10.0);         
    defineObsProperty("lluvia", 0.0);          
    defineObsProperty("humedad", 50.0);        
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
    execInternalOp("ciclo", ++sesion, intervalo);
  }

  @OPERATION
  public void desactivar() {
    sesion++;
    getObsProperty("status").updateValue("inactiva");
    if (hasObsProperty("medicion")) removeObsProperty("medicion");
  }

  // Mide cada "intervalo" ms mientras la estacion este activa
  @INTERNAL_OPERATION
  private void ciclo(long turno, int intervalo) {
    while (turno == sesion) {
      await_time(intervalo);
      if (turno == sesion) medir();
    }
  }

    // Cada sensor genera un numero aleatorio dentro de su rango
  private void medir() {
    int t = -10 + rnd.nextInt(51);          // -10 a 40 ºC
    int p = 980 + rnd.nextInt(61);    // 980 a 1040 hPa
    int v = rnd.nextInt(101);         // 0 a 100 km/h
    int ll = rnd.nextInt(51);         // 0 a 50 mm
    int h = rnd.nextInt(101);         // 0 a 100 %

    getObsProperty("temperatura").updateValue(t);
    getObsProperty("presion").updateValue(p);
    getObsProperty("viento").updateValue(v);
    getObsProperty("lluvia").updateValue(ll);
    getObsProperty("humedad").updateValue(h);
    if (hasObsProperty("medicion")) {
      getObsProperty("medicion").updateValues(t, p, v, ll, h);
    } else {
      defineObsProperty("medicion", t, p, v, ll, h);
    }

    //log("Medicion: " + t + "ºC, " + p + "hPa, " + v + "km/h, " + ll + "mm, " + h + "%");

  }

}


