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
