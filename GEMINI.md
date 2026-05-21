# Instrucciones de Eficiencia (Minimizar Cuota)

Para reducir el consumo de tokens y cuota (actualmente 25% por turno), se establecen las siguientes reglas obligatorias:

1. **Brevedad Extrema:** Las respuestas de texto deben ser de máximo 2 líneas. No usar saludos, despedidas ni explicaciones de lo que harás.
2. **Optimización de Herramientas:**
   - Usar `--json` en comandos de Salesforce para procesar solo datos necesarios.
   - No listar directorios completos si no es necesario.
3. **Gestión de Contexto:**
   - No repetir información del Roadmap o de la Org que ya esté en `session_cache.md`.
   - Si la respuesta es un "Sí" o "No", responder solo esa palabra.
4. **Modo Silencioso:** No llamar a `update_topic` para tareas triviales, solo para cambios de fase mayores.
