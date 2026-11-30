<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { extractErrorMessage } from '@/lib/api'
import {
  DIET_TYPES,
  DIET_TYPE_LABELS,
  fetchCuisines,
  fetchRecipe,
  fetchUnits,
  RECIPE_CATEGORIES,
  RECIPE_CATEGORY_LABELS,
  SEASONS,
  SEASON_LABELS,
  updateRecipe,
  type DietType,
  type RecipeCategory,
  type Season,
} from '@/lib/recipes'
import AppIcon from '@/components/AppIcon.vue'

const route = useRoute()
const router = useRouter()
const recipeId = route.params.id as string

const title = ref('')
const cuisine = ref('')
const category = ref<RecipeCategory | ''>('')
const dietType = ref<DietType | ''>('')
const seasons = ref<Season[]>([])
const needsSide = ref<'' | 'yes' | 'no'>('')
const sideSuggestion = ref('')
const description = ref('')
const instructionsText = ref('')
const servings = ref<number | null>(null)
const prepTimeMinutes = ref<number | null>(null)
const cookTimeMinutes = ref<number | null>(null)
const caloriesPerServing = ref<number | null>(null)
const proteinPerServingG = ref<number | null>(null)
const carbsPerServingG = ref<number | null>(null)
const fatPerServingG = ref<number | null>(null)

interface IngredientRow {
  name: string
  quantity: number | null
  unit: string
  notes: string
}

const ingredientRows = reactive<IngredientRow[]>([])

const cuisines = ref<string[]>([])
const units = ref<string[]>([])

const isLoading = ref(false)
const isSubmitting = ref(false)
const errorMessage = ref('')

function addIngredientRow() {
  ingredientRows.push({ name: '', quantity: null, unit: '', notes: '' })
}

function removeIngredientRow(index: number) {
  ingredientRows.splice(index, 1)
}

const isYearRound = computed(() => SEASONS.every((season) => seasons.value.includes(season)))

function toggleYearRound() {
  seasons.value = isYearRound.value ? [] : [...SEASONS]
}

onMounted(async () => {
  // Cuisine/unit suggestions are a nice-to-have for the datalists below;
  // load them independently so a failure here never blocks the recipe from
  // loading.
  fetchCuisines()
    .then((result) => {
      cuisines.value = result
    })
    .catch(() => {
      // Suggestions stay empty; the field still works as a plain text input.
    })

  fetchUnits()
    .then((result) => {
      units.value = result
    })
    .catch(() => {
      // Suggestions stay empty; the field still works as a plain text input.
    })

  isLoading.value = true

  try {
    const recipe = await fetchRecipe(recipeId)

    title.value = recipe.title
    cuisine.value = recipe.cuisine ?? ''
    category.value = recipe.category ?? ''
    dietType.value = recipe.diet_type ?? ''
    seasons.value = recipe.seasons ?? []
    needsSide.value = recipe.needs_side === null ? '' : recipe.needs_side ? 'yes' : 'no'
    sideSuggestion.value = recipe.side_suggestion ?? ''
    description.value = recipe.description ?? ''
    instructionsText.value = recipe.instructions.join('\n')
    servings.value = recipe.servings
    prepTimeMinutes.value = recipe.prep_time_minutes
    cookTimeMinutes.value = recipe.cook_time_minutes
    caloriesPerServing.value = recipe.calories_per_serving
    proteinPerServingG.value = recipe.protein_per_serving_g ? Number(recipe.protein_per_serving_g) : null
    carbsPerServingG.value = recipe.carbs_per_serving_g ? Number(recipe.carbs_per_serving_g) : null
    fatPerServingG.value = recipe.fat_per_serving_g ? Number(recipe.fat_per_serving_g) : null

    ingredientRows.push(
      ...recipe.ingredients.map((ingredient) => ({
        name: ingredient.name,
        quantity: Number(ingredient.quantity),
        unit: ingredient.unit,
        notes: ingredient.notes ?? '',
      })),
    )
  } catch (error) {
    errorMessage.value = extractErrorMessage(error)
  } finally {
    isLoading.value = false
  }
})

async function handleSubmit() {
  const instructions = instructionsText.value
    .split('\n')
    .map((line) => line.trim())
    .filter((line) => line.length > 0)

  if (instructions.length === 0) {
    errorMessage.value = 'Bitte mindestens einen Zubereitungsschritt angeben.'
    return
  }

  const invalidIngredient = ingredientRows.find(
    (row) => !row.name.trim() || !row.unit.trim() || row.quantity === null,
  )

  if (invalidIngredient) {
    errorMessage.value = 'Bitte bei allen Zutaten Name, Menge und Einheit angeben.'
    return
  }

  errorMessage.value = ''
  isSubmitting.value = true

  try {
    await updateRecipe(recipeId, {
      title: title.value,
      cuisine: cuisine.value || null,
      category: category.value || null,
      diet_type: dietType.value || null,
      seasons: seasons.value.length > 0 ? seasons.value : null,
      needs_side: needsSide.value === '' ? null : needsSide.value === 'yes',
      side_suggestion: needsSide.value === 'yes' ? sideSuggestion.value.trim() || null : null,
      description: description.value || null,
      instructions,
      servings: servings.value ?? undefined,
      prep_time_minutes: prepTimeMinutes.value,
      cook_time_minutes: cookTimeMinutes.value,
      calories_per_serving: caloriesPerServing.value,
      protein_per_serving_g: proteinPerServingG.value,
      carbs_per_serving_g: carbsPerServingG.value,
      fat_per_serving_g: fatPerServingG.value,
      ingredients: ingredientRows.map((row) => ({
        name: row.name.trim(),
        quantity: row.quantity as number,
        unit: row.unit.trim(),
        notes: row.notes.trim() || null,
      })),
    })

    await router.push({ name: 'recipe-detail', params: { id: recipeId } })
  } catch (error) {
    errorMessage.value = extractErrorMessage(error)
  } finally {
    isSubmitting.value = false
  }
}
</script>

<template>
  <main class="recipe-edit">
    <RouterLink :to="{ name: 'recipe-detail', params: { id: recipeId } }" class="back-link">
      <AppIcon name="chevron-left" :size="16" />
      Zurück zum Rezept
    </RouterLink>

    <h1>Rezept bearbeiten</h1>

    <p v-if="isLoading" class="hint">Lädt…</p>

    <form v-else @submit.prevent="handleSubmit">
      <label>
        Titel
        <input v-model="title" type="text" required />
      </label>

      <label>
        Küche (optional)
        <input v-model="cuisine" type="text" list="cuisine-suggestions" autocomplete="off" />
        <datalist id="cuisine-suggestions">
          <option v-for="option in cuisines" :key="option" :value="option" />
        </datalist>
      </label>

      <label>
        Kategorie
        <select v-model="category">
          <option value="">Keine Angabe</option>
          <option v-for="option in RECIPE_CATEGORIES" :key="option" :value="option">
            {{ RECIPE_CATEGORY_LABELS[option] }}
          </option>
        </select>
      </label>

      <label>
        Ernährungsform
        <select v-model="dietType">
          <option value="">Keine Angabe</option>
          <option v-for="option in DIET_TYPES" :key="option" :value="option">
            {{ DIET_TYPE_LABELS[option] }}
          </option>
        </select>
      </label>

      <fieldset class="season-field">
        <legend>Saison</legend>
        <div class="season-options">
          <label v-for="season in SEASONS" :key="season" class="season-option">
            <input v-model="seasons" type="checkbox" :value="season" />
            {{ SEASON_LABELS[season] }}
          </label>
          <button type="button" class="secondary year-round" :class="{ active: isYearRound }" @click="toggleYearRound">
            Ganzjährig
          </button>
        </div>
      </fieldset>

      <label>
        Braucht eine Beilage?
        <select v-model="needsSide">
          <option value="">Keine Angabe</option>
          <option value="yes">Ja, wird mit Beilage serviert</option>
          <option value="no">Nein, ist allein ein vollständiges Essen</option>
        </select>
      </label>

      <label v-if="needsSide === 'yes'">
        Beilagen-Vorschlag (optional)
        <input
          v-model="sideSuggestion"
          type="text"
          maxlength="255"
          placeholder="z. B. Kartoffelpüree, Reis oder Baguette"
        />
      </label>

      <label>
        Beschreibung (optional)
        <textarea v-model="description" rows="2"></textarea>
      </label>

      <div class="grid">
        <label>
          Portionen
          <input v-model.number="servings" type="number" min="1" required />
        </label>
        <label>
          Vorbereitung (Min.)
          <input v-model.number="prepTimeMinutes" type="number" min="0" />
        </label>
        <label>
          Kochzeit (Min.)
          <input v-model.number="cookTimeMinutes" type="number" min="0" />
        </label>
        <label>
          Kalorien/Portion
          <input v-model.number="caloriesPerServing" type="number" min="0" />
        </label>
        <label>
          Protein/Portion (g)
          <input v-model.number="proteinPerServingG" type="number" min="0" step="0.01" />
        </label>
        <label>
          Kohlenhydrate/Portion (g)
          <input v-model.number="carbsPerServingG" type="number" min="0" step="0.01" />
        </label>
        <label>
          Fett/Portion (g)
          <input v-model.number="fatPerServingG" type="number" min="0" step="0.01" />
        </label>
      </div>

      <label>
        Zubereitung (ein Schritt pro Zeile)
        <textarea v-model="instructionsText" rows="6" required></textarea>
      </label>

      <fieldset>
        <legend>Zutaten</legend>

        <div v-for="(row, index) in ingredientRows" :key="index" class="ingredient-row">
          <input v-model="row.name" type="text" placeholder="Name" required />
          <input v-model.number="row.quantity" type="number" min="0" step="0.01" placeholder="Menge" required />
          <input
            v-model="row.unit"
            type="text"
            placeholder="Einheit"
            list="unit-suggestions"
            autocomplete="off"
            required
          />
          <input v-model="row.notes" type="text" placeholder="Notiz (optional)" />
          <button type="button" class="remove" title="Entfernen" @click="removeIngredientRow(index)">
            <AppIcon name="close" :size="15" />
          </button>
        </div>

        <datalist id="unit-suggestions">
          <option v-for="option in units" :key="option" :value="option" />
        </datalist>

        <button type="button" class="secondary add-row" @click="addIngredientRow">
          <AppIcon name="plus" :size="15" />
          Zutat hinzufügen
        </button>
      </fieldset>

      <p v-if="errorMessage" class="error">{{ errorMessage }}</p>

      <div class="actions">
        <RouterLink :to="{ name: 'recipe-detail', params: { id: recipeId } }" class="secondary-link">
          Abbrechen
        </RouterLink>
        <button type="submit" :disabled="isSubmitting">
          {{ isSubmitting ? 'Wird gespeichert…' : 'Speichern' }}
        </button>
      </div>
    </form>
  </main>
</template>

<style scoped>
.recipe-edit {
  max-width: 720px;
  margin: 0 auto;
  padding: 2rem 1.5rem;
}

.back-link {
  display: inline-flex;
  align-items: center;
  gap: 0.3rem;
  margin-bottom: 1rem;
  color: var(--color-muted);
  text-decoration: none;
  font-size: 0.9rem;
  font-weight: 500;
}

.back-link:hover {
  color: var(--color-text);
}

.hint {
  color: var(--color-muted);
}

form {
  display: flex;
  flex-direction: column;
  gap: 1rem;
}

label {
  display: flex;
  flex-direction: column;
  gap: 0.4rem;
  font-size: 0.8125rem;
  font-weight: 600;
  color: var(--color-muted);
}

input,
textarea,
select {
  padding: 0.6rem 0.75rem;
  border: 1px solid var(--color-border);
  border-radius: var(--radius-md);
  background: var(--color-surface);
  color: var(--color-text);
  font-size: 0.9375rem;
  font-family: inherit;
}

textarea {
  resize: vertical;
}

.grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(160px, 1fr));
  gap: 1rem;
}

fieldset {
  border: 1px solid var(--color-border);
  border-radius: var(--radius-lg);
  padding: 1rem;
  display: flex;
  flex-direction: column;
  gap: 0.6rem;
}

legend {
  font-size: 0.8125rem;
  font-weight: 600;
  color: var(--color-muted);
  padding: 0 0.35rem;
}

.season-options {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 0.75rem 1.25rem;
}

.season-option {
  flex-direction: row;
  align-items: center;
  gap: 0.5rem;
  font-size: 0.9375rem;
  font-weight: 500;
  color: var(--color-text);
  cursor: pointer;
}

.season-option input {
  width: 1.15rem;
  height: 1.15rem;
  padding: 0;
  accent-color: var(--color-accent);
}

button.year-round {
  padding: 0.35rem 0.9rem;
  border-radius: var(--radius-pill);
  font-size: 0.8125rem;
}

button.year-round.active {
  background: var(--color-tint);
  border-color: var(--color-accent);
  color: var(--color-tint-text);
}

.ingredient-row {
  display: grid;
  grid-template-columns: 2fr 1fr 1fr 2fr auto;
  gap: 0.5rem;
  align-items: center;
}

.ingredient-row input {
  font-size: 0.9rem;
}

.remove {
  border: none;
  background: none;
  color: var(--color-muted);
  cursor: pointer;
  padding: 0.3rem;
  border-radius: 8px;
  display: flex;
}

.remove:hover {
  color: #e0554f;
  background: var(--color-surface-2);
  box-shadow: none;
}

.add-row {
  align-self: flex-start;
  display: flex;
  align-items: center;
  gap: 0.4rem;
}

.error {
  color: #e0554f;
  font-size: 0.9rem;
}

.actions {
  display: flex;
  justify-content: flex-end;
  align-items: center;
  gap: 1rem;
}

.secondary-link {
  color: var(--color-muted);
  text-decoration: none;
  font-size: 0.9rem;
  font-weight: 500;
}

button {
  height: 2.75rem;
  padding: 0 1.1rem;
  border: none;
  border-radius: var(--radius-md);
  background: var(--color-accent);
  color: var(--color-on-accent);
  font-weight: 600;
  font-size: 0.9375rem;
  cursor: pointer;
}

button:hover:not(:disabled) {
  background: var(--color-accent-hover);
  box-shadow: var(--shadow-md);
}

button.secondary {
  height: auto;
  background: var(--color-surface-2);
  color: var(--color-text);
  border: 1px solid var(--color-border);
  font-weight: 500;
  padding: 0.6rem 1rem;
}

button:disabled {
  opacity: 0.6;
  cursor: not-allowed;
}

/* Phones: one ingredient becomes a small block – name, then quantity + unit,
   then the note – instead of five columns side by side. */
@media (max-width: 640px) {
  .ingredient-row {
    grid-template-columns: minmax(0, 1fr) minmax(0, 1fr) 2.75rem;
    padding-bottom: 0.75rem;
    border-bottom: 1px solid var(--color-border);
  }

  .ingredient-row input {
    width: 100%;
    min-width: 0;
  }

  .ingredient-row input:nth-of-type(1) {
    grid-column: 1 / 3;
  }

  .ingredient-row input:nth-of-type(4) {
    grid-column: 1 / -1;
  }

  .ingredient-row .remove {
    grid-column: 3;
    grid-row: 1;
    width: 2.75rem;
    justify-content: center;
    align-items: center;
    padding: 0;
  }
}
</style>
