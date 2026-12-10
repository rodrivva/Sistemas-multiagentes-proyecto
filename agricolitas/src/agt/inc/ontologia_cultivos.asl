// Perfiles de simulación: tiempo favorable en ms, rendimiento en kg/m² y unidad.
perfil_cultivo("maiz", 120000, 1.0, "kg").
perfil_cultivo("trigo", 90000, 0.6, "kg").
perfil_cultivo("cebada", 60000, 0.45, "kg").

// Rangos inclusivos: temperatura (°C), humedad del aire y del suelo (%).
temperatura_cultivo("maiz", 20, 32).
temperatura_cultivo("trigo", 12, 25).
temperatura_cultivo("cebada", 10, 24).
humedad_aire_cultivo("maiz", 55, 85).
humedad_aire_cultivo("trigo", 40, 75).
humedad_aire_cultivo("cebada", 35, 70).
humedad_suelo_cultivo("maiz", 60, 85).
humedad_suelo_cultivo("trigo", 45, 75).
humedad_suelo_cultivo("cebada", 35, 65).

// Máximos de viento (km/h) y lluvia (mm por medición).
maximos_viento_lluvia("maiz", 35, 30).
maximos_viento_lluvia("trigo", 45, 25).
maximos_viento_lluvia("cebada", 50, 20).

// La presión admisible (hPa) es común. El suelo puede conservar agua tras el riego.
condiciones_idoneas(C, T, P, V, L, H, S) :-
    temperatura_cultivo(C, Tmin, Tmax) & T >= Tmin & T <= Tmax
    & humedad_aire_cultivo(C, Hmin, Hmax) & H >= Hmin & H <= Hmax
    & humedad_suelo_cultivo(C, Smin, Smax) & S >= Smin & S <= Smax
    & maximos_viento_lluvia(C, Vmax, Lmax) & V >= 0 & V <= Vmax
    & L >= 0 & L <= Lmax & P >= 980 & P <= 1040.

// Hecho por Chema: lote base por cada km² o fracción, con cantidades enteras.
// El arado y el tractor se liberan al cerrar; las semillas se consumen al sembrar.
requisitos_siembra("maiz", [recurso(tractor,1),recurso(arado,1),recurso(semilla_maiz,1)]).
requisitos_siembra("trigo", [recurso(tractor,1),recurso(arado,1),recurso(semilla_trigo,1)]).
requisitos_siembra("cebada", [recurso(tractor,1),recurso(arado,1),recurso(semilla_cebada,1)]).

// La superficie está en m². ceil se calcula con floor para reutilizar las
// funciones aritméticas disponibles en Jason.
lote_siembra(C, Area, Lista) :-
    .number(Area) & Area > 0
    & Unidades = 0 - math.floor(0 - Area / 1000000)
    & Unidades <= 2147483647
    & requisitos_siembra(C, Base) & escalar_siembra(Base, Unidades, Lista).
escalar_siembra([], _, []).
escalar_siembra([recurso(T,N)|Resto], U, [recurso(T,Cantidad)|Escalada]) :-
    Cantidad = N * U & escalar_siembra(Resto, U, Escalada).

// Los dos gestores consultan el historial de la misma parcela al tramitar la siembra.
lote_siembra(P, C, Area, Lista) :-
    P::ultima_cosecha("ninguno",_,_) & lote_siembra(C, Area, Lista).
lote_siembra(P, C, Area, Lista) :-
    P::ultima_cosecha(Anterior,_,_) & Anterior \== "ninguno"
    & lote_siembra(C, Area, Base)
    // La única abonadora se añade al lote ya escalado, incluso para parcelas de varios km².
    & .concat(Base, [recurso(abonadora,1)], Lista).

// Hecho por Chema: cada lote de cosecha cubre 10 000 m² o fracción.
requisitos_cosecha("maiz", [recurso(cosechadora,1),recurso(tractor,1),recurso(remolque,1)]).
requisitos_cosecha("trigo", [recurso(cosechadora,1),recurso(tractor,1),recurso(remolque,1)]).
requisitos_cosecha("cebada", [recurso(cosechadora,1),recurso(tractor,1),recurso(remolque,1)]).
lote_cosecha(C, Area, Lista) :-
    .number(Area) & Area > 0
    & Unidades = 0 - math.floor(0 - Area / 10000)
    & Unidades > 0 & Unidades <= 2147483647
    & requisitos_cosecha(C, Base) & escalar_siembra(Base, Unidades, Lista).

// Hecho por Chema: rendimiento simulado en m² por segundo y equipo completo.
rendimiento_labor(siembra,250).
rendimiento_labor(cosecha,500).
equipos_labor(siembra,L,E) :- .member(recurso(tractor,T),L) & .member(recurso(arado,A),L)
    & .min([T,A],E).
equipos_labor(cosecha,L,E) :- .member(recurso(tractor,T),L) & .member(recurso(remolque,R),L)
    & .member(recurso(cosechadora,C),L) & .min([T,R,C],E).
// La resta vale cero para cualquier superficie finita.
duracion_labor(Tipo,Area,L,E,Seg) :- .number(Area) & Area > 0 & (Area - Area) == 0
    & equipos_labor(Tipo,L,E) & E > 0 & rendimiento_labor(Tipo,R) & R > 0
    & Redondeo = 0 - math.floor(0 - Area / (E * R)) & .max([1,Redondeo],Seg).

puede_regar(P,E,C) :- P::id(Id) & estacion_riego(Id,E,"activa") & clima_riego(Id,E,_,_,_,_,0,_)
    & P::cosechable(false) & P::cultivo(C) & humedad_suelo_cultivo(C,_,_).

iniciar_riego(C,H) :- humedad_suelo_cultivo(C,Min,_) & H < Min.
detener_riego(C,H) :- humedad_suelo_cultivo(C,_,Max) & H >= Max.

// Kilómetros recorridos según el tamaño de la parcela (área en m²).
// Se aplica un mínimo de 0.1 km para parcelas muy pequeñas.
// Hecho por Chema: supuesto de simulación, una pasada cubre una franja
// de 3 m (3000 m²/km). Tractor y aperos comparten el recorrido de la labor.
factor_km_m2(tractor, 3000.0).
factor_km_m2(arado, 3000.0).
// La abonadora cubre toda la parcela en la pasada de preparación.
factor_km_m2(abonadora, 3000.0).
factor_km_m2(cosechadora, 3000.0).
factor_km_m2(remolque, 3000.0).
factor_km_m2(fumigadora, 1000.0).
factor_km_m2(excavadora, 500.0).

km_por_parcela(Tipo, Area, Km) :-
    .number(Area) & Area > 0 & factor_km_m2(Tipo, Divisor) &
    Km = math.max(0.1, Area / Divisor).
