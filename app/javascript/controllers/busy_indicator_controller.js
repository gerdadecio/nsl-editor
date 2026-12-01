import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="busy-indicator"
//
// Shows that a slow remote request is under way: a "Working..." message, a
// spinner, and disabled buttons. Put it on the button or link
// (click->busy-indicator#start) or on the form
// (submit->busy-indicator#start). It doesn't prevent the default, so
// rails-ujs still sends the remote request, and the .js.erb response undoes
// whatever needs undoing.
//
// If the request fails without running a .js.erb response (a 500, a timeout,
// a lost connection), rails-ujs fires ajax:error and this controller undoes
// what start() did itself, so the page isn't left with a spinner that never
// stops. It listens only for ajax:error, never ajax:complete: on success the
// .js.erb response decides what stays disabled.
//
// The disabled attribute stops buttons and inputs, but links ignore it. To
// stop a link being clicked twice, give it data-disable (rails-ujs), too.
//
// Each value is a space-separated list of element ids:
//
//   disable       - set the disabled attribute
//   disableClass  - add the "disabled" class (for tab links, which ignore
//                   the attribute)
//   show          - remove the "hidden" class (spinners, result containers)
//   empty         - clear the contents (old error messages)
//
// plus an optional message:
//
//   messageIn     - id of the element to show the message in
//   message       - the text (set as text, never as HTML)
//   messageClass  - class for the span that wraps the text, e.g. "green"
//
// It replaces batch_submit.js, loader_bulk_show_stats_ops.js,
// name_delete_form_submit.js and confirm_name_refresh_children_button_click.js.
export default class extends Controller {
  static values = {
    disable: String,
    disableClass: String,
    show: String,
    empty: String,
    messageIn: String,
    message: String,
    messageClass: String,
  }

  disconnect() {
    this.#stopListening()
  }

  start() {
    const undo = []

    this.#each(this.disableValue, (element) => {
      if (element.hasAttribute("disabled")) return
      element.setAttribute("disabled", "true")
      undo.push(() => element.removeAttribute("disabled"))
    })
    this.#each(this.disableClassValue, (element) => {
      if (element.classList.contains("disabled")) return
      element.classList.add("disabled")
      undo.push(() => element.classList.remove("disabled"))
    })
    this.#each(this.emptyValue, (element) => { element.innerHTML = "" })
    this.#showMessage(undo)
    this.#each(this.showValue, (element) => {
      if (!element.classList.contains("hidden")) return
      element.classList.remove("hidden")
      undo.push(() => element.classList.add("hidden"))
    })

    this.#listenForFailure(undo)
  }

  #showMessage(undo) {
    if (!this.hasMessageValue) return
    this.#each(this.messageInValue, (element) => {
      const span = document.createElement("span")
      if (this.messageClassValue) span.className = this.messageClassValue
      span.textContent = this.messageValue
      element.replaceChildren(span)
      undo.push(() => span.remove())
    })
  }

  // rails-ujs fires the ajax:* events on the form for a form submit (even
  // when a submit button carries this controller) and on the link for a
  // remote link.
  #listenForFailure(undo) {
    this.#stopListening()
    const source = this.element.form || this.element
    const onError = () => undo.reverse().forEach((step) => step())
    const onComplete = () => this.#stopListening()
    source.addEventListener("ajax:error", onError)
    source.addEventListener("ajax:complete", onComplete)
    this.stopListening = () => {
      source.removeEventListener("ajax:error", onError)
      source.removeEventListener("ajax:complete", onComplete)
    }
  }

  #stopListening() {
    this.stopListening?.()
    this.stopListening = null
  }

  #each(ids, callback) {
    ids.split(/\s+/).filter(Boolean).forEach((id) => {
      const element = document.getElementById(id)
      if (element) callback(element)
    })
  }
}
