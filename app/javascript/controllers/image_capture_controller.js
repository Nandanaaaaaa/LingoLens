import { Controller } from "@hotwired/stimulus"

// Handles direct file picker upload preview and live webcam capture into the
// same Rails Active Storage file input via the DataTransfer API.
export default class extends Controller {
  static targets = [
    "fileInput",
    "fileName",
    "preview",
    "previewWrapper",
    "video",
    "canvas",
    "cameraPanel",
    "cameraError",
    "uploadButton",
    "cameraButton"
  ]

  connect() {
    this.stream = null
    this.objectUrl = null
  }

  disconnect() {
    this.stopCamera()
    this.revokePreviewUrl()
  }

  pickFile() {
    this.stopCamera()
    this.cameraPanelTarget.hidden = true
    this.uploadButtonTarget.classList.add("is-active")
    this.cameraButtonTarget.classList.remove("is-active")
    this.fileInputTarget.click()
  }

  async showCameraMode() {
    this.cameraPanelTarget.hidden = false
    this.cameraButtonTarget.classList.add("is-active")
    this.uploadButtonTarget.classList.remove("is-active")
    this.clearError()

    if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) {
      this.showError("Camera capture is not supported in this browser. Please click Upload Image instead.")
      return
    }

    try {
      this.stream = await navigator.mediaDevices.getUserMedia({
        video: { facingMode: "environment" },
        audio: false
      })
      this.videoTarget.srcObject = this.stream
    } catch (error) {
      this.showError("Could not access camera. Check browser permissions or click Upload Image instead.")
    }
  }

  previewSelectedFile() {
    const file = this.fileInputTarget.files[0]
    if (!file) return

    this.setPreviewFromBlob(file, file.name)
  }

  capturePhoto() {
    const video = this.videoTarget
    if (!video.videoWidth || !video.videoHeight) return

    const canvas = this.canvasTarget
    canvas.width = video.videoWidth
    canvas.height = video.videoHeight

    const context = canvas.getContext("2d")
    context.drawImage(video, 0, 0, canvas.width, canvas.height)

    canvas.toBlob((blob) => {
      if (!blob) return

      const filename = `capture-${Date.now()}.jpg`
      const file = new File([blob], filename, { type: "image/jpeg" })
      const transfer = new DataTransfer()
      transfer.items.add(file)
      this.fileInputTarget.files = transfer.files

      this.setPreviewFromBlob(file, filename)
      this.stopCamera()
      this.cameraPanelTarget.hidden = true
      this.uploadButtonTarget.classList.add("is-active")
      this.cameraButtonTarget.classList.remove("is-active")
    }, "image/jpeg", 0.92)
  }

  setPreviewFromBlob(blob, name) {
    this.revokePreviewUrl()
    this.objectUrl = URL.createObjectURL(blob)
    this.previewTarget.src = this.objectUrl
    if (this.hasFileNameTarget) {
      this.fileNameTarget.textContent = name
    }
    this.previewWrapperTarget.hidden = false
  }

  revokePreviewUrl() {
    if (this.objectUrl) {
      URL.revokeObjectURL(this.objectUrl)
      this.objectUrl = null
    }
  }

  stopCamera() {
    if (this.stream) {
      this.stream.getTracks().forEach((track) => track.stop())
      this.stream = null
    }
    if (this.hasVideoTarget) {
      this.videoTarget.srcObject = null
    }
  }

  showError(message) {
    this.cameraErrorTarget.textContent = message
    this.cameraErrorTarget.hidden = false
  }

  clearError() {
    this.cameraErrorTarget.textContent = ""
    this.cameraErrorTarget.hidden = true
  }
}
