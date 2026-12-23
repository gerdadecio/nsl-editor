import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="name-parent-family"
//
// Keeps the name form's Family field in step with its Parent field: picking
// a parent fills Family in from that parent's own family, which is what the
// old typeahead.js wiring did in its typeahead:selected/autocompleted
// handlers (app/javascript/typeaheads/for_name/parent.js, now gone).
//
// It wraps the Parent field rather than sitting on it, so the field itself
// stays on the shared autocomplete partial with no per-field controller of
// its own; autocomplete.change bubbles up to here.
//
// The family comes from the picked suggestion itself - the endpoint
// publishes it as data-family-id/data-family-value on each option, see
// Name::Typeaheads#name_parent_suggestions. Hybrid and cultivar names take
// their parents from endpoints that send no family with a suggestion, so
// this is a no-op for them, as the old wiring also was: only the plain
// parent typeahead ever set the family.
export default class extends Controller {
  // Wired via data-action="autocomplete.change->name-parent-family#sync"
  sync(event) {
    const picked = event.detail.selected
    if (!picked || picked.dataset.familyId === undefined) return

    const previousFamily = this.currentFamily()

    const hidden = document.getElementById("name_family_id")
    if (hidden) hidden.value = picked.dataset.familyId

    this.showFamily(picked.dataset.familyValue || "")
    // Picking a second family-less parent finds Family already empty: keep
    // the note naming the family it had before the first.
    if (picked.dataset.familyId) {
      this.noteClearedFamily("")
    } else if (previousFamily) {
      this.noteClearedFamily(previousFamily)
    }
  }

  // Wired via data-action="autocomplete.change@document->name-parent-family#hideNoteOnceFamilySet".
  // A parent above family rank (an order, a class, ...) has no family, so
  // picking one clears Family - on purpose, since such a parent doesn't say
  // which family the name is in. sync then shows a note under Family naming
  // the family it had. Once Family holds a family again - picked from its
  // own suggestions, or set by picking another parent - the note goes.
  hideNoteOnceFamilySet() {
    const hidden = document.getElementById("name_family_id")
    if (hidden && hidden.value) this.noteClearedFamily("")
  }

  // The family shown before a pick, minus the " | rank | status | ..."
  // detail a pick from the Family suggestions leaves in the input.
  currentFamily() {
    const input = document.getElementById("name-family-typeahead")
    if (!input) return ""

    return input.value.split("|")[0].trim()
  }

  // Shows the note naming the family that was cleared, or hides it when
  // there is none. textContent, not innerHTML: the family name is data.
  noteClearedFamily(previousFamily) {
    const note = document.getElementById("name-family-cleared-note")
    if (!note) return

    if (previousFamily) {
      note.textContent = `The chosen parent has no family, so Family was cleared (it was ${previousFamily}). Please choose a family.`
      note.classList.remove("hidden")
    } else {
      note.textContent = ""
      note.classList.add("hidden")
    }
  }

  // The Family field is a stimulus-autocomplete field too now
  // (app/views/names/form/_family.html.erb), so its input is a plain input
  // and writing to it is enough: the library reads the value back off the
  // element when it queries rather than keeping its own copy, which is
  // what the typeahead.js widget this replaced did.
  //
  // Family is only rendered for names that require one
  // (Name::Familyable#requires_family?), so the field can legitimately be
  // absent from the form.
  showFamily(value) {
    const input = document.getElementById("name-family-typeahead")
    if (!input) return

    input.value = value
  }
}
