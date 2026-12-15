// Agente Coordinador de Incidencias (Rodrigo)
// Implementa el rol Recruiter del FIPA Recruiting Interaction Protocol (FIPA SC00031G)
// integrado con el Directory Facilitator (DF) y el artefacto GUI RegistroIncidencias.

/* Initial beliefs and rules */

// Excluye al propio solicitante y al coordinador de la lista de candidatos del DF
filtrar_candidatos([], _, _, []).
filtrar_candidatos([H|T], Solicitante, Yo, R) :-
    H == Solicitante & filtrar_candidatos(T, Solicitante, Yo, R).
filtrar_candidatos([H|T], Solicitante, Yo, R) :-
    H == Yo & filtrar_candidatos(T, Solicitante, Yo, R).
filtrar_candidatos([H|T], Solicitante, Yo, [H|R]) :-
    H \== Solicitante & H \== Yo & filtrar_candidatos(T, Solicitante, Yo, R).

// Configuracion de votacion de catastrofes (solo los 4 agentes del proyecto)
ronda_catastrofe_seq(0).
opciones_catastrofe([0, 20, 40, 60, 80, 100]).
timeout_catastrofe(5000).
es_postor_auxiliar(ag_cultivo2).
es_postor_auxiliar(ag_cultivo3).

filtrar_votantes([], []).
filtrar_votantes([H|T], R) :-
    (es_postor_auxiliar(H) | .member(H, T)) & filtrar_votantes(T, R).
filtrar_votantes([H|T], [H|R]) :-
    not es_postor_auxiliar(H) & not .member(H, T) & filtrar_votantes(T, R).

/* Initial goals */

!start.

/* Plans */

+!start : true
    <- .print("Agente coordinador_de_incidencias iniciado").

// ============================================================================
// Planes organización 
// ============================================================================

+!inicializar_coordinador[scheme(S), source(self)]
    <- .print("Ejecutando inicializar_coordinador en esquema ", S);
       .df_register("coordinador_incidencias");
       .print("Agente coordinador_de_incidencias iniciado y registrado en DF.");
       reg::logEvento("Coordinador de incidencias iniciado. Primera votacion de catastrofe en 10s.");
       !!lanzar_votacion_inicial.

// ============================================================================
// Coordinacion del esquema dinamico MOISE: votacion_catastrofe
// ============================================================================

+!lanzar_votacion_inicial
    <- .wait(10000);
       !iniciar_votacion_catastrofe.

+reg::solicitar_votacion_catastrofe
    <- .print("[Coordinador] Solicitud manual de votacion de catastrofe desde la GUI.");
       !iniciar_votacion_catastrofe.

@iniciar_votacion_cat[atomic]
+!iniciar_votacion_catastrofe
    : not votacion_catastrofe_activa(_)
      & group(expl1, explotacion, GrId)
      & joined(o, OrgWId)
    <- ?ronda_catastrofe_seq(N);
       Siguiente = N + 1;
       -+ronda_catastrofe_seq(Siguiente);
       .concat("sch_cat_", Siguiente, SchStr);
       .term2string(SchName, SchStr);
       +votacion_catastrofe_activa(SchName);
       createScheme(SchName, votacion_catastrofe, SchId)[wid(OrgWId)];
       focus(SchId)[wid(OrgWId)];
       addScheme(SchName)[artifact_id(GrId)];
       .concat("Esquema dinamico de votacion creado: ", SchStr, Msg);
       reg::logEvento(Msg);
       .print("[Coordinador] Esquema dinamico ", SchName, " creado para votacion de catastrofe.").

+!iniciar_votacion_catastrofe
    <- .print("[Coordinador] Ya hay una votacion de catastrofes en curso o la organizacion no esta lista.");
       reg::logEvento("Votacion ignorada: ya hay una ronda de catastrofe en curso.").

+!censo_catastrofe[scheme(S), source(self)]
    <- .findall(A, play(A, _, expl1), Todos);
       ?filtrar_votantes(Todos, Censo);
       -+censo_catastrofe_actual(Censo);
       .print("[Coordinador] Censo de votacion (", S, "): ", Censo).

+!abrir_votacion_catastrofe[scheme(S), source(self)]
    <- ?censo_catastrofe_actual(Censo);
       ?opciones_catastrofe(Opciones);
       ?timeout_catastrofe(Timeout);
       cat::open(Opciones, Censo, Timeout);
       .term2string(Censo, CensoStr);
       .concat("Votacion de catastrofe abierta (", S, ") -> votantes=", CensoStr, Msg);
       reg::logEvento(Msg).

+!cerrar_votacion_catastrofe[scheme(S), source(self)]
    <- cat::close;
       ?cat::ronda(Ronda);
       ?cat::result(Media);
       ?cat::catastrofe(Cat);
       ?cat::objetivo_catastrofe(Obj);
       .concat("Votacion ronda ", Ronda, " cerrada -> media=", Media,
               ", catastrofe=", Cat, ", objetivo=", Obj, Msg);
       reg::logEvento(Msg);
       .print("[Coordinador] ", Msg);
       !!retirar_esquema_catastrofe(S).

+!retirar_esquema_catastrofe(SchName)
    : scheme(SchName, _, SchId)
    <- .wait(200);
       -votacion_catastrofe_activa(SchName);
       destroy[artifact_id(SchId)];
       .print("[Coordinador] Esquema de votacion ", SchName, " cerrado y destruido.").
+!retirar_esquema_catastrofe(SchName)
    <- -votacion_catastrofe_activa(SchName).

+!calcular_voto_catastrofe(_Ronda, Opciones, Voto)
    <- ?reg::abiertas(Ab);
       ?reg::fallidas(Fa);
       .random(Z);
       Sesgo = math.min(10, (Ab * 4) + (Fa * 2));
       Riesgo = math.max(0, math.min(100, math.floor(Z * 101) + Sesgo));
       ?elegir_voto(Opciones, Riesgo, Voto).

+!registrar_incidencia[scheme(SchName), source(self)]
    : incidencia_de_esquema(SchName, Id)
    <- .print("registrar_incidencia cumplida en ", SchName, " para ", Id).

+!reclutar_resolutor[scheme(SchName), source(self)]
    : incidencia_de_esquema(SchName, Id)
      & incidencia(Id, Solicitante, Tipo, Detalles, _, _, _)
    <- .print("Ejecutando reclutar_resolutor en ", SchName, " para ", Id);
       !!reclutar(Id, Solicitante, Tipo, Detalles).

+!cerrar_incidencia[scheme(SchName), source(self)]
    : incidencia_de_esquema(SchName, Id)
    <- .print("cerrar_incidencia cumplida en ", SchName, " para ", Id);
       -esquema_incidencia(Id, SchName);
       -incidencia_de_esquema(SchName, Id).

+!retirar_esquema_incidencia(Id)
    : esquema_incidencia(Id, SchName)
      & scheme(SchName, _, SchId)
    <- .wait(150);
       -esquema_incidencia(Id, SchName);
       -incidencia_de_esquema(SchName, Id);
       destroy[artifact_id(SchId)];
       .print("Esquema fallido ", SchName, " cerrado y destruido.").
+!retirar_esquema_incidencia(_).

// ============================================================================
// FASE 1: Recepcion de solicitud PROXY (FIPA Recruiting)
// ============================================================================

@recibir_proxy_valido[atomic] //el atomic evita que lleguen dos PROXY al mismo tiempo y se creen dos esquemas para la misma incidencia, y que se solapen los candidatos de la lista de fallback
+!kqml_received(Sender, proxy, proxy(incidencia(Tipo), resolver(Id, Tipo, Detalles, Solicitante), _Condiciones), _MsgId)
    : not incidencia(Id, _, _, _, _, _, _) & group(expl1, explotacion, GrId) & joined(o, OrgWId) // para que no lleguen incidencias duplicadas -> si pasa se salta al plan @recibir_proxy_duplicado
    <- .print("PROXY recibido de ", Sender, " -> incidencia=", Id, ", tipo=", Tipo);
       +incidencia(Id, Solicitante, Tipo, Detalles, buscando, ninguno, []); //guardo la creencia de la incidencia; asin puedo manejar incidencias concurrentes sin mezclar candidatos de la lista de fallback
       .term2string(Detalles, DetallesStr);
       reg::registrarIncidencia(Id, Solicitante, Tipo, DetallesStr); //lo registro en la GUI
       .send(Sender, agree, proxy_aceptado(Id));
       .term2string(Id, IdStr);
       .concat("sch_", IdStr, SchStr);
       .term2string(SchName, SchStr);
       +esquema_incidencia(Id, SchName);
       +incidencia_de_esquema(SchName, Id);
       createScheme(SchName, gestion_incidencia, SchId)[wid(OrgWId)]; //se crea el esquema dinamico definido en org.xml de gestion_incidencia, que tiene los roles de resolver y solicitante
       focus(SchId)[wid(OrgWId)]; //como hay dos workspaces hay que indicar en cual se ejecuta el esquema dinamico o da error
       addScheme(SchName)[artifact_id(GrId)];
       .print("Esquema dinamico ", SchName, " creado para ", Id).

@recibir_proxy_valido_sin_org[atomic] //Para probar proxy que no esten unidos a la organización (agentes de prueba). Sin uso actual
+!kqml_received(Sender, proxy, proxy(incidencia(Tipo), resolver(Id, Tipo, Detalles, Solicitante), _Condiciones), _MsgId)
    : not incidencia(Id, _, _, _, _, _, _)
    <- .print("PROXY recibido de ", Sender, " -> incidencia=", Id, ", tipo=", Tipo);
       +incidencia(Id, Solicitante, Tipo, Detalles, buscando, ninguno, []);
       .term2string(Detalles, DetallesStr);
       reg::registrarIncidencia(Id, Solicitante, Tipo, DetallesStr);
       .send(Sender, agree, proxy_aceptado(Id));
       !!reclutar(Id, Solicitante, Tipo, Detalles).

@recibir_proxy_duplicado[atomic]
+!kqml_received(Sender, proxy, proxy(incidencia(_Tipo), resolver(Id, _T, _Detalles, _Solicitante), _Cond), _MsgId)
    : incidencia(Id, _, _, _, _, _, _)
    <- .print("PROXY rechazado: incidencia duplicada ", Id);
       .concat("PROXY rechazado (duplicada): ", Id, Msg);
       reg::logEvento(Msg);
       .send(Sender, refuse, motivo(Id, incidencia_duplicada)).

@recibir_proxy_invalido[atomic]
+!kqml_received(Sender, proxy, Contenido, _MsgId)
    <- .print("PROXY rechazado por formato invalido de ", Sender, ": ", Contenido);
       .term2string(Contenido, ContStr);
       .concat("PROXY rechazado (formato invalido) de ", Sender, ": ", ContStr, Msg);
       reg::logEvento(Msg);
       .send(Sender, refuse, motivo(desconocido, formato_proxy_invalido)).

// ============================================================================
// FASE 2: Descubrimiento de agentes capaces en el DF y seleccion de candidato
// ============================================================================

+!reclutar(Id, Solicitante, Tipo, Detalles)
    <- .concat("incidencia(", Tipo, ")", Servicio);
       .df_search(Servicio, TodosCandidatos);
       .my_name(Yo);
       ?filtrar_candidatos(TodosCandidatos, Solicitante, Yo, Candidatos); //Me excluyo a mi mismo y al solicitante de la lista de candidatos con la creencia filtrar_candidatos/4
       .print("Busqueda DF para '", Servicio, "' -> candidatos=", Candidatos);
       .term2string(Candidatos, CandStr);
       .concat("DF search '", Servicio, "' para [", Id, "] -> ", CandStr, Msg);
       reg::logEvento(Msg);
       !asignar_o_fallar(Id, Solicitante, Tipo, Detalles, Candidatos).

// Sin agentes capaces -> failure-no-match. Se usa para la incidencia de radiacion
@sin_candidatos[atomic]
+!asignar_o_fallar(Id, Solicitante, Tipo, Detalles, [])
    <- .print("Sin candidatos capaces para ", Id, " (", Tipo, "). Enviando failure(no_match).");
       -incidencia(Id, Solicitante, Tipo, Detalles, _, _, _);
       +incidencia(Id, Solicitante, Tipo, Detalles, fallida, ninguno, []);
       reg::marcarFallida(Id, "no_match: sin agentes capaces en DF");
       .send(Solicitante, failure, no_match(Id, Tipo));
       !!retirar_esquema_incidencia(Id).

// Hay candidatos -> reclutar al primero y guardar el resto para fallback
@reclutar_primero[atomic]
+!asignar_o_fallar(Id, Solicitante, Tipo, Detalles, [Candidato | Resto])
    <- .print("Enviando REQUEST de reclutamiento a ", Candidato, " para ", Id, " (fallback=", Resto, ").");
       -incidencia(Id, Solicitante, Tipo, Detalles, _, _, _);
       +incidencia(Id, Solicitante, Tipo, Detalles, esperando_respuesta, Candidato, Resto);
       .concat("Reclutando a ", Candidato, " para [", Id, "]...", Msg);
       reg::logEvento(Msg);
       .send(Candidato, request, resolver(Id, Tipo, Detalles, Solicitante)).

// ============================================================================
// FASE 3: Respuesta del agente reclutado (AGREE / REFUSE) y fallback
// ============================================================================

// El candidato acepta -> informar proxy_done al solicitante
@candidato_acepta[atomic]
+!kqml_received(Reclutado, agree, incidencia_aceptada(Id), _MsgId)
    : incidencia(Id, Solicitante, Tipo, Detalles, esperando_respuesta, Reclutado, Resto)
    <- .print(" ", Reclutado, " acepto ", Id, ". Informando proxy_done a ", Solicitante, ".");
       -incidencia(Id, Solicitante, Tipo, Detalles, esperando_respuesta, Reclutado, Resto);
       +incidencia(Id, Solicitante, Tipo, Detalles, asignada, Reclutado, Resto);
       reg::asignarIncidencia(Id, Reclutado);
       .send(Solicitante, inform, proxy_done(Id, Reclutado)).

// El candidato rechaza -> probar siguiente candidato de la lista de fallback
@candidato_rechaza[atomic]
+!kqml_received(Candidato, refuse, incidencia_rechazada(Id, Motivo), _MsgId)
    : incidencia(Id, Solicitante, Tipo, Detalles, esperando_respuesta, Candidato, Resto)
    <- .print(" ", Candidato, " rechazo ", Id, " (", Motivo, "). Probando fallback: ", Resto);
       .concat(Candidato, " rechazo [", Id, "] (", Motivo, "). Probando siguiente candidato...", Msg);
       reg::logEvento(Msg);
       !intentar_siguiente_candidato(Id, Solicitante, Tipo, Detalles, Resto).

// No quedan mas candidatos -> failure-proxy
@fallback_agotado[atomic]
+!intentar_siguiente_candidato(Id, Solicitante, Tipo, Detalles, [])
    <- .print(" Todos los candidatos rechazaron ", Id, ". Enviando failure(proxy_failed).");
       -incidencia(Id, Solicitante, Tipo, Detalles, _, _, _);
       +incidencia(Id, Solicitante, Tipo, Detalles, fallida, ninguno, []);
       reg::marcarFallida(Id, "proxy_failed: todos los candidatos rechazaron");
       .send(Solicitante, failure, proxy_failed(Id, Tipo));
       !!retirar_esquema_incidencia(Id).

// Reclutar al siguiente candidato disponible
@fallback_siguiente[atomic]
+!intentar_siguiente_candidato(Id, Solicitante, Tipo, Detalles, [Siguiente | Resto])
    <- .print("Reintentando reclutamiento de ", Id, " con ", Siguiente, ".");
       -incidencia(Id, Solicitante, Tipo, Detalles, _, _, _);
       +incidencia(Id, Solicitante, Tipo, Detalles, esperando_respuesta, Siguiente, Resto);
       .concat("Fallback: reclutando a ", Siguiente, " para [", Id, "]...", Msg);
       reg::logEvento(Msg);
       .send(Siguiente, request, resolver(Id, Tipo, Detalles, Solicitante)).

// ============================================================================
// FASE 4: Cierre de incidencia notificado por el agente reclutado
// ============================================================================

@cerrar_incidencia_ok[atomic]
+!kqml_received(Reclutado, inform, incidencia_cerrada(Id, Resultado), _MsgId)
    : incidencia(Id, Solicitante, Tipo, Detalles, asignada, Reclutado, Resto)
    <- .print("Incidencia ", Id, " cerrada por ", Reclutado, " con resultado: ", Resultado);
       -incidencia(Id, Solicitante, Tipo, Detalles, asignada, Reclutado, Resto);
       +incidencia(Id, Solicitante, Tipo, Detalles, resuelta, Reclutado, []);
       .term2string(Resultado, ResStr);
       reg::cerrarIncidencia(Id, ResStr).

@cerrar_incidencia_fallo[atomic]
+!kqml_received(Reclutado, failure, incidencia_fallida_ejecucion(Id, Motivo), _MsgId)
    : incidencia(Id, Solicitante, Tipo, Detalles, asignada, Reclutado, Resto)
    <- .print("Incidencia ", Id, " fallo durante ejecucion en ", Reclutado, ": ", Motivo);
       -incidencia(Id, Solicitante, Tipo, Detalles, asignada, Reclutado, Resto);
       +incidencia(Id, Solicitante, Tipo, Detalles, fallida, Reclutado, []);
       .term2string(Motivo, MotivoStr);
       reg::marcarFallida(Id, MotivoStr).

{ include("inc/votacion_catastrofes.asl") }
{ include("$jacamo/templates/common-cartago.asl") }
{ include("$jacamo/templates/common-moise.asl") }
{ include("$moise/asl/org-obedient.asl") }
