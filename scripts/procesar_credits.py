import pandas as pd
import ast

# PASO 1: leer el archivo completo 
df = pd.read_csv('datos_originales/credits.csv')

print(f"Total de películas en el archivo: {len(df)}")

# Listas vacías donde vamos a ir juntando los resultados
filas_cast = []
filas_crew = []

# Contadores de errores, para saber si algo salió mal
errores_cast = 0
errores_crew = 0

# PASO 2: recorrer cada fila (cada película) del archivo
for index, row in df.iterrows():
    movie_id = row['id']

    # --- Procesar la columna 'cast' de esta película ---
    try:
        lista_cast = ast.literal_eval(row['cast'])
        for actor in lista_cast:
            filas_cast.append({
                'movie_id': movie_id,
                'nombre_actor': actor.get('name'),
                'personaje': actor.get('character'),
                'genero': actor.get('gender'),
                'orden': actor.get('order')
            })
    except Exception:
        errores_cast += 1

    # --- Procesar la columna 'crew' de esta película ---
    try:
        lista_crew = ast.literal_eval(row['crew'])
        for persona in lista_crew:
            filas_crew.append({
                'movie_id': movie_id,
                'name': persona.get('name'),
                'job': persona.get('job'),
                'department': persona.get('department'),
                'gender': persona.get('gender')
            })
    except Exception:
        errores_crew += 1

# PASO 3: avisar cómo salió todo
print(f"Filas generadas para movie_cast (antes de quitar duplicados): {len(filas_cast)}")
print(f"Filas generadas para movie_crew (antes de quitar duplicados): {len(filas_crew)}")
print(f"Películas con error al parsear 'cast': {errores_cast}")
print(f"Películas con error al parsear 'crew': {errores_crew}")

# PASO 4: convertir las listas en tablas
df_cast = pd.DataFrame(filas_cast)
df_crew = pd.DataFrame(filas_crew)

# PASO 4.5: quitar filas 100% duplicadas
filas_cast_antes = len(df_cast)
filas_crew_antes = len(df_crew)

df_cast = df_cast.drop_duplicates()
df_crew = df_crew.drop_duplicates()

print(f"\nDuplicados quitados en movie_cast: {filas_cast_antes - len(df_cast)}")
print(f"Duplicados quitados en movie_crew: {filas_crew_antes - len(df_crew)}")
print(f"Filas finales movie_cast: {len(df_cast)}")
print(f"Filas finales movie_crew: {len(df_crew)}")

# PASO 5: guardar como CSV
df_cast.to_csv('datos_limpios/movie_cast.csv', index=False)
df_crew.to_csv('datos_limpios/movie_crew.csv', index=False)

print("\nListo. Archivos guardados en datos_limpios/")