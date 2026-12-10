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
    <- .print("Agente supervisor_ambiental iniciado").

// ============================================================================
// Planes organización
// ============================================================================

+!inicializar_ambiente[scheme(S), source(self)]
    <- .print("Ejecutando inicializar_ambiente en esquema ", S);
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
    <- true.

+!registrar_meteorologia
    <- .df_register("humedad_suelo"); .df_register("meteorologia").

@abrir_monitor[atomic]
+registro::alta_parcela(_,Nombre,Id,"lista") : not ventana(Id,_)
    <- .concat("monitor_",Nombre,Artefacto);
       ?joined(w,W);
       makeArtifact(Artefacto,"gui.ConstantesAmbientales",[Nombre,Id],A)[wid(W)];
       ?registro::estacion_parcela(Id,NombreEstacion);
       lookupArtifact(NombreEstacion,Est)[wid(W)];
       .term2string(Ns,NombreEstacion);
       Ns::focus(Est)[wid(W)];
       +estacion_local(Id,Ns);
       Ns::activar(5000);
       +ventana(Id,A);
       !mostrar_ambiente(Id,A).

@refrescar_ambiente[atomic]
+!mostrar_ambiente(Id,A)
    <- ?estacion_local(Id,Ns);
       ?Ns::estado_estacion(E,S);
       estado(E,S)[artifact_id(A)];
       if (Ns::muestra_clima(E,_,T,P,V,L,H)) { clima(T,P,V,L,H)[artifact_id(A)] }
       if (Ns::humedad_suelo(Id,U,E,_)) { suelo(U)[artifact_id(A)] }.

@alta_meteorologia[atomic]
+!kqml_received(Ag, subscribe, meteorologia, _)
    <- +suscriptor_meteorologia(Ag);
       for (estacion_local(Id,Ns)) {
           ?Ns::estado_estacion(E,S);
           .send(Ag,inform,estado_meteorologia(Id,E,S));
           if (Ns::muestra_clima(E,N,T,P,V,L,H)) {
               .send(Ag,inform,medicion_meteorologica(Id,E,N,T,P,V,L,H))
           }
       }.

+!kqml_received(Ag,request,consultar_suelo(Id,E,Q),_)
    <- if (estacion_local(Id,Ns) & Ns::humedad_suelo(Id,H,E,N)) {
           .send(Ag,inform,respuesta_suelo(Id,E,Q,N,H))
       } else { .send(Ag,inform,sin_suelo(Id,E,Q)) }.

+Ns::humedad_suelo(Id,_,E,N) : estacion_local(Id,Ns)
    <- !difundir(cambio_suelo(Id,E,N));
       if (ventana(Id,A)) { !mostrar_ambiente(Id,A) }.
+Ns::muestra_clima(E,N,T,P,V,L,H) : estacion_local(Id,Ns)
    <- !difundir(medicion_meteorologica(Id,E,N,T,P,V,L,H));
       if (ventana(Id,A)) { !mostrar_ambiente(Id,A); updateLogs("Medición meteorológica")[artifact_id(A)] }.
+Ns::estado_estacion(E,S) : estacion_local(Id,Ns)
    <- !difundir(estado_meteorologia(Id,E,S));
       if (ventana(Id,A)) { !mostrar_ambiente(Id,A) }.

+!difundir(M) <- for (suscriptor_meteorologia(A)) { .send(A,inform,M) }.

// Planes de resolucion de incidencias (invocados tras aceptar REQUEST)
// ============================================================================

+!ejecutar_resolucion(Id, alerta_meteorologica, Detalles, Solicitante)
    <- .print("[SupervisorAmbiental] Gestionando alerta meteorologica (", Id, "): ", Detalles);
       // TODO (David): consultar EstacionMeteorologica y emitir medidas de proteccion
       .wait(400);
       !finalizar_incidencia(Id, alerta_meteorologica, Solicitante, protocolo_clima_activado).

+!ejecutar_resolucion(Id, plaga, detalles(Objetivo, Motivo), Solicitante)
    <- .print("[SupervisorAmbiental] Aplicando protocolo contra plaga (", Id, "): ", Objetivo, " (", Motivo, ")");
       !registrar_log_parcela(Objetivo, "Protocolo fitosanitario aplicado contra plaga de gamusinos");
       .wait(400);
       !finalizar_incidencia(Id, plaga, Solicitante, tratamiento_fitosanitario_aplicado).

+!ejecutar_resolucion(Id, plaga, Detalles, Solicitante)
    <- .print("[SupervisorAmbiental] Aplicando protocolo contra plaga (", Id, "): ", Detalles);
       .wait(400);
       !finalizar_incidencia(Id, plaga, Solicitante, tratamiento_fitosanitario_aplicado).

+!ejecutar_resolucion(Id, sequia, detalles(Objetivo, Motivo), Solicitante)
    <- .print("[SupervisorAmbiental] Ajustando estrategia de riego por sequia (", Id, "): ", Objetivo, " (", Motivo, ")");
       !registrar_log_parcela(Objetivo, "Alerta de sequia extrema atendida: pauta de riego reforzada");
       .wait(400);
       !finalizar_incidencia(Id, sequia, Solicitante, riego_ajustado_por_sequia).

+!ejecutar_resolucion(Id, sequia, Detalles, Solicitante)
    <- .print("[SupervisorAmbiental] Ajustando estrategia de riego por sequia (", Id, "): ", Detalles);
       .wait(400);
       !finalizar_incidencia(Id, sequia, Solicitante, riego_ajustado_por_sequia).

+!registrar_log_parcela(Objetivo, Mensaje)
    : registro::alta_parcela(_, Objetivo, IdParcela, _) & ventana(IdParcela, A)
    <- updateLogs(Mensaje)[artifact_id(A)].
+!registrar_log_parcela(_, _).

+!ejecutar_resolucion(Id, problema_riego, Detalles, Solicitante)
    <- .print("[SupervisorAmbiental] Reajustando parametros de riego (", Id, "): ", Detalles);
       .wait(400);
       !finalizar_incidencia(Id, problema_riego, Solicitante, parametros_riego_corregidos).

// ============================================================================
// Reacciones si el propio Supervisor Ambiental notifica incidencias (Initiator)
// ============================================================================

+incidencia_resuelta(IdDes, desescombro_parcela, Resultado, Resolutor)
    : desescombro_pendiente(IdDes, Objetivo, Ronda)
    <- -desescombro_pendiente(IdDes, Objetivo, Ronda);
       .print("[SupervisorAmbiental] Desescombro ", IdDes, " completado por ", Resolutor, " (", Resultado, "). Solicitando reinicio de parcela...");
       !registrar_log_parcela(Objetivo, "Desescombro con excavadora completado: solicitando reinicio de parcela");
       .concat("cat_r", Ronda, "_meteorito", IdStr);
       .term2string(Id, IdStr);
       !notificar_incidencia(Id, reinicio_parcela, detalles(Objetivo, meteorito)).

+incidencia_resuelta(Id, Tipo, Resultado, Resolutor)
    <- .print("[SupervisorAmbiental] Incidencia propia ", Id, " (", Tipo, ") resuelta por ", Resolutor, ": ", Resultado).

+incidencia_fallida(Id, Motivo)
    <- if (desescombro_pendiente(Id, _, _)) { -desescombro_pendiente(Id, _, _) }
       .print("[SupervisorAmbiental] Incidencia propia ", Id, " fallida: ", Motivo).

// ============================================================================
// Reacciones y votacion frente al artefacto Catastrofes
// ============================================================================

+cat::catastrofe_ocurrida(Ronda, "tormenta_electrica", _Media, Objetivo)
    : Objetivo \== "ninguno"
    <- .concat("cat_r", Ronda, "_tormenta", IdStr);
       .term2string(Id, IdStr);
       !notificar_incidencia(Id, averia_maquinaria, detalles(Objetivo, tormenta_electrica)).

+cat::catastrofe_ocurrida(Ronda, "meteorito", _Media, Objetivo)
    : Objetivo \== "ninguno"
    <- .concat("cat_r", Ronda, "_desescombro", IdDesStr);
       .term2string(IdDes, IdDesStr);
       +desescombro_pendiente(IdDes, Objetivo, Ronda);
       !registrar_log_parcela(Objetivo, "Impacto de meteorito detectado: solicitando desescombro con excavadora y analisis de radiacion");
       !notificar_incidencia(IdDes, desescombro_parcela, detalles(Objetivo, meteorito));
       .concat("cat_r", Ronda, "_radiacion", IdRadStr);
       .term2string(IdRad, IdRadStr);
       !notificar_incidencia(IdRad, analisis_radiacion_espacial, detalles(Objetivo, radiacion_meteorito)).

+!calcular_voto_catastrofe(_Ronda, Opciones, Voto)
    <- .random(Z);
       if (estacion_local(_, Ns) & Ns::muestra_clima(_, _, T, _, V, Ll, _)) {
           Sesgo = math.min(10, math.max(-10, (T - 22) + ((V - 12) * 0.2) + (Ll * 0.5)))
       } else {
           Sesgo = 0
       }
       Riesgo = math.max(0, math.min(100, math.floor(Z * 101) + Sesgo));
       ?elegir_voto(Opciones, Riesgo, Voto).

// ============================================================================
// Reacciones y votacion frente al artefacto Catastrofes
// ============================================================================

+cat::catastrofe_ocurrida(Ronda, "tormenta_electrica", _Media, Objetivo)
    : Objetivo \== "ninguno"
    <- .concat("cat_r", Ronda, "_tormenta", IdStr);
       .term2string(Id, IdStr);
       !notificar_incidencia(Id, averia_maquinaria, detalles(Objetivo, tormenta_electrica)).

+cat::catastrofe_ocurrida(Ronda, "meteorito", _Media, Objetivo)
    : Objetivo \== "ninguno"
    <- .concat("cat_r", Ronda, "_meteorito", IdStr);
       .term2string(Id, IdStr);
       !registrar_log_parcela(Objetivo, "Impacto de meteorito detectado: solicitando reinicio de parcela y analisis de radiacion");
       !notificar_incidencia(Id, reinicio_parcela, detalles(Objetivo, meteorito));
       .concat("cat_r", Ronda, "_radiacion", IdRadStr);
       .term2string(IdRad, IdRadStr);
       !notificar_incidencia(IdRad, analisis_radiacion_espacial, detalles(Objetivo, radiacion_meteorito)).

+!calcular_voto_catastrofe(_Ronda, Opciones, Voto)
    <- .random(Z);
       if (estacion_local(_, Ns) & Ns::muestra_clima(_, _, T, _, V, Ll, _)) {
           Sesgo = math.min(10, math.max(-10, (T - 22) + ((V - 12) * 0.2) + (Ll * 0.5)))
       } else {
           Sesgo = 0
       }
       Riesgo = math.max(0, math.min(100, math.floor(Z * 101) + Sesgo));
       ?elegir_voto(Opciones, Riesgo, Voto).

{ include("inc/fipa_recruiting_participant.asl") }
{ include("inc/fipa_recruiting_initiator.asl") }
{ include("inc/votacion_catastrofes.asl") }
{ include("$jacamo/templates/common-cartago.asl") }
{ include("$jacamo/templates/common-moise.asl") }
{ include("$moise/asl/org-obedient.asl") }
