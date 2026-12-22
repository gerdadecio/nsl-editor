import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="enter-to-confirm"
//
// Enter on a two-step copy form: the first Enter does what the "Copy" link
// does (shows the Confirm/Cancel container), the next Enter does what the
// Confirm button does. Put it on the form with
// data-action="keydown.enter->enter-to-confirm#press" and mark three
// elements inside the form:
//
//   reveal    - the "Copy" link (it carries confirm-action#reveal)
//   container - the Confirm/Cancel container, hidden until revealed
//   confirm   - the Confirm submit button
//
// It clicks the link or button natively, so Enter goes through the same
// handlers as a mouse click (confirm-action#reveal, the form's submit
// actions, rails-ujs). The targets are scoped to the form, so two copy forms
// on one tab never act on each other's buttons.
//
// It leaves Enter alone when something has already handled it (picking a
// stimulus-autocomplete suggestion calls preventDefault) and when focus is
// on a link or button, so Enter on Cancel still cancels.
//
// It replaces copy_name_form_enter.js and copy_instance_for_name.js.
export default class extends Controller {
  static targets = ["reveal", "container", "confirm"]

  press(event) {
    if (event.defaultPrevented || event.isComposing) return
    if (event.target.closest("a, button, textarea, [type=submit]")) return
    if (!this.hasRevealTarget || !this.hasContainerTarget || !this.hasConfirmTarget) return

    event.preventDefault()
    if (this.containerTarget.classList.contains("hidden")) {
      this.revealTarget.click()
    } else {
      this.confirmTarget.click()
    }
  }
}
