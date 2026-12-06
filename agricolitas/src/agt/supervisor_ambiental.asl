// Agente Supervisor Ambiental (David)
// Integrado como Participant (agente reclutable) e Initiator del protocolo FIPA Recruiting.
// Expone sus capacidades ambientales en el Directory Facilitator (DF).

/* Initial beliefs and rules */

// Reglas de disponibilidad/medios para aceptar incidencias ambientales
puede_resolver(alerta_meteorologica, _) :- true.
puede_resolver(plaga, _)                :- true.
puede_resolver(sequia, _)               :- true.
puede_resolver(problema_riego, _)       :- true.

/* Initial goals */

!start.

/* Plans */

+!start : true
    <- .print("[SupervisorAmbiental] Agente supervisor_ambiental iniciado, esperando metas organizacionales.").

// ============================================================================
// Planes organizacionales (MOISE / ORA4MAS)
// ============================================================================

+!inicializar_ambiente[scheme(S), source(self)]
    <- .print("[SupervisorAmbiental/Org] Ejecutando meta inicializar_ambiente en esquema ", S);
       !registrar_incidencias;
       !iniciar_meteorologia;
       !registrar_meteorologia.


// ============================================================================
// Limpieza del start
// ============================================================================

+!registrar_incidencias
    <- .df_register("incidencia(alerta_meteorologica)");
       .df_register("incidencia(plaga)");
       .df_register("incidencia(sequia)");
       .df_register("incidencia(problema_riego)");
       .print("[SupervisorAmbiental] Iniciado y registrado en DF para incidencias ambientales.").

+!iniciar_meteorologia
    <- est::activar(5000);
       ?est::status(S);
       ?est::medicion(T,P,V,Ll,H);
       const::updateWeatherData(S,T,P,V,Ll,H).

+!registrar_meteorologia
    <- .df_register("meteorologia");
       .print("[SupervisorAmbiental] registrado en actividades de meteorología").


// El gestor solicita la suscripción
+!kqml_received(Suscriptor, subscribe, meteorologia, _MsgId)
    <- +suscriptor_meteorologia(Suscriptor);
       ?est::status(S);
       .send(Suscriptor, inform, estado_meteorologia(S));
       .print("[SupervisorAmbiental] Suscriptor añadido: ", Suscriptor).

// Cada medición nueva actualiza la interfaz y se envía al gestor
+est::medicion(T, P, V, Ll, H)
    <- ?est::status(S);
       const::updateWeatherData(S, T, P, V, Ll, H);
       for (suscriptor_meteorologia(Destinatario)) {
           .send(Destinatario, inform, estado_meteorologia(S));
           .send(Destinatario, inform,
                 medicion_meteorologica(T, P, V, Ll, H))
       };
       const::updateLogs("Log de medición enviado").

// Propaga cambios de estado sin intentar leer una medición inexistente
+est::status(S)
    <- for (suscriptor_meteorologia(Destinatario)) {
           .send(Destinatario, inform, estado_meteorologia(S))
       }.

// ============================================================================
// Control del tiempo atmosferico y el como lo muestra
// ============================================================================

+est::status(S)
    <- ?est::medicion(T,P,V,Ll,H);
    const::updateWeatherData(S,T,P,V,Ll,H).

+est::medicion(T,P,V,Ll,H)
    <- ?est::status(S);
    const::updateWeatherData(S,T,P,V,Ll,H).

// ============================================================================
// Planes de resolucion de incidencias (invocados tras aceptar REQUEST)
// ============================================================================

+!ejecutar_resolucion(Id, alerta_meteorologica, Detalles, Solicitante)
    <- .print("[SupervisorAmbiental] Gestionando alerta meteorologica (", Id, "): ", Detalles);
       // TODO (David): consultar EstacionMeteorologica y emitir medidas de proteccion
       .wait(400);
       !finalizar_incidencia(Id, alerta_meteorologica, Solicitante, protocolo_clima_activado).

+!ejecutar_resolucion(Id, plaga, Detalles, Solicitante)
    <- .print("[SupervisorAmbiental] Aplicando protocolo contra plaga (", Id, "): ", Detalles);
       // TODO (David): coordinar tratamiento fitosanitario
       .wait(400);
       !finalizar_incidencia(Id, plaga, Solicitante, tratamiento_fitosanitario_aplicado).

+!ejecutar_resolucion(Id, sequia, Detalles, Solicitante)
    <- .print("[SupervisorAmbiental] Ajustando estrategia de riego por sequia (", Id, "): ", Detalles);
       // TODO (David): ajustar caudal/horario en SistemaRiego
       .wait(400);
       !finalizar_incidencia(Id, sequia, Solicitante, riego_ajustado_por_sequia).

+!ejecutar_resolucion(Id, problema_riego, Detalles, Solicitante)
    <- .print("[SupervisorAmbiental] Reajustando parametros de riego (", Id, "): ", Detalles);
       .wait(400);
       !finalizar_incidencia(Id, problema_riego, Solicitante, parametros_riego_corregidos).

// ============================================================================
// Reacciones si el propio Supervisor Ambiental notifica incidencias (Initiator)
// ============================================================================

+incidencia_resuelta(Id, Tipo, Resultado, Resolutor)
    <- .print("[SupervisorAmbiental] Incidencia propia ", Id, " (", Tipo, ") resuelta por ", Resolutor, ": ", Resultado).

+incidencia_fallida(Id, Motivo)
    <- .print("[SupervisorAmbiental] Incidencia propia ", Id, " fallida: ", Motivo).

{ include("inc/fipa_recruiting_participant.asl") }
{ include("inc/fipa_recruiting_initiator.asl") }
{ include("$jacamo/templates/common-cartago.asl") }
{ include("$jacamo/templates/common-moise.asl") }
{ include("$moise/asl/org-obedient.asl") }
