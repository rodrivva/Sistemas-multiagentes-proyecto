// Agente Gestor de Recursos (Guillermo)
// Integrado como Participant (agente reclutable) del protocolo FIPA Recruiting.
// Expone sus capacidades de resolucion en el Directory Facilitator (DF).
// Agente Gestor de Recursos (Guillermo)
// Integrado como Participant (agente reclutable) del protocolo FIPA Recruiting.
// Expone sus capacidades de resolucion en el Directory Facilitator (DF).

/* Initial beliefs and rules */

// Reglas de disponibilidad/medios para aceptar incidencias reclutadas
// (Guillermo puede refinar estas reglas consultando propiedades observables de Maquinaria/Material)
puede_resolver(averia_maquinaria, _) :- not ocupado_reparacion.
puede_resolver(falta_recursos, _)    :- true.
puede_resolver(mantenimiento, _)     :- true.
puede_resolver(problema_riego, _)    :- true.

// Reglas de disponibilidad/medios para aceptar incidencias reclutadas
// (Guillermo puede refinar estas reglas consultando propiedades observables de Maquinaria/Material)
puede_resolver(averia_maquinaria, _) :- not ocupado_reparacion.
puede_resolver(falta_recursos, _)    :- true.
puede_resolver(mantenimiento, _)     :- true.
puede_resolver(problema_riego, _)    :- true.

/* Initial goals */

!start.

/* Plans */

+!start : true
    <- .df_register("incidencia(averia_maquinaria)");
       .df_register("incidencia(falta_recursos)");
       .df_register("incidencia(mantenimiento)");
       .df_register("incidencia(problema_riego)");
       .print("[GestorRecursos] Iniciado y registrado en DF para incidencias de recursos y maquinaria.").

// ============================================================================
// Planes de resolucion de incidencias (invocados tras aceptar REQUEST)
// ============================================================================

+!ejecutar_resolucion(Id, averia_maquinaria, Detalles, Solicitante)
    <- .print("[GestorRecursos] Resolviendo averia de maquinaria (", Id, "): ", Detalles);
       // TODO (Guillermo): invocar mantenimiento/sustitucion en el artefacto de maquinaria correspondiente
       .wait(400);
       !finalizar_incidencia(Id, averia_maquinaria, Solicitante, maquinaria_reparada).

+!ejecutar_resolucion(Id, falta_recursos, Detalles, Solicitante)
    <- .print("[GestorRecursos] Suministrando recursos faltantes (", Id, "): ", Detalles);
       // TODO (Guillermo): reservar/asignar material o semillas disponibles
       .wait(400);
       !finalizar_incidencia(Id, falta_recursos, Solicitante, recursos_asignados).

+!ejecutar_resolucion(Id, mantenimiento, Detalles, Solicitante)
    <- .print("[GestorRecursos] Ejecutando mantenimiento preventivo (", Id, "): ", Detalles);
       // TODO (Guillermo): invocar hacerMantenimiento en el artefacto de maquinaria
       .wait(400);
       !finalizar_incidencia(Id, mantenimiento, Solicitante, mantenimiento_completado).

+!ejecutar_resolucion(Id, problema_riego, Detalles, Solicitante)
    <- .print("[GestorRecursos] Revisando suministro/equipo de riego (", Id, "): ", Detalles);
       .wait(400);
       !finalizar_incidencia(Id, problema_riego, Solicitante, equipo_riego_revisado).

{ include("inc/cosecha_participante.asl") }
{ include("inc/fipa_recruiting_participant.asl") }
{ include("$jacamo/templates/common-cartago.asl") }
{ include("$jacamo/templates/common-moise.asl") }
{ include("$moise/asl/org-obedient.asl") }
