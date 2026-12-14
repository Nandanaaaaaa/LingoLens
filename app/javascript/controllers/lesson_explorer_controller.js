import { Controller } from "@hotwired/stimulus"

// Coordinates clicking bounding boxes on the image and object chips
// to display the corresponding rich vocabulary card.
export default class extends Controller {
  static targets = [ "box", "chip", "card" ]

  connect() {
    if (this.chipTargets.length > 0) {
      this.activateObject(this.chipTargets[0].dataset.objectId)
    }
  }

  select(event) {
    const objectId = event.currentTarget.dataset.objectId
    if (objectId) {
      this.activateObject(objectId)
    }
  }

  activateObject(objectId) {
    this.boxTargets.forEach((el) => {
      el.classList.toggle("is-active", el.dataset.objectId === objectId)
    })

    this.chipTargets.forEach((el) => {
      el.classList.toggle("is-active", el.dataset.objectId === objectId)
    })

    this.cardTargets.forEach((el) => {
      el.hidden = el.dataset.objectId !== objectId
    })
  }
}
