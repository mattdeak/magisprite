const TRANSITION_TIME = 250
const SLIDESHOW_INTERVAL = 5000

let SpriteGrid = {
  mounted() {
    // Parse sprites data from data attribute
    this.sprites = JSON.parse(this.el.dataset.sprites);
    this.currentIndex = 0;
    this.fadeIn = true;
    this.transitioning = false;
    this.isZoomModalOpen = false;

    // Cache DOM elements
    this.spriteContainer = this.el.querySelector("#sprite-container");
    this.prevButton = this.el.querySelector("#prev-button");
    this.nextButton = this.el.querySelector("#next-button");
    this.zoomModal = this.el.querySelector("#zoom-modal");
    this.closeModalButton = this.el.querySelector("#close-modal");
    this.zoomedImage = this.el.querySelector("#zoomed-image");

    // Bind event listeners
    this.prevButton.addEventListener("click", () => this.handleTransition("previous"));
    this.nextButton.addEventListener("click", () => this.handleTransition("next"));
    this.closeModalButton.addEventListener("click", () => this.closeZoomModal());
    this.spriteContainer.addEventListener("click", () => this.openZoomModal());

    // Initial render
    this.renderSprite();

    // prefetch
    this.prefetchImages();

    // Setup interval for auto-transition
    this.setupAutoTransition();
  },


  prefetchImages() {
    this.sprites.forEach(sprite => {
      if (sprite.source) {
        const img = new Image();
        img.src = sprite.source;
      }
    });
  },

  renderSprite() {
    const sprite = this.sprites[this.currentIndex];
    if (!sprite) return;

    // Handle fade-out
    this.spriteContainer.classList.remove("opacity-100");
    this.spriteContainer.classList.add("opacity-0");

    setTimeout(() => {
      // Update sprite content
      this.spriteContainer.innerHTML = `
        ${sprite.size ? `<p class="mb-2 text-center text-sm font-medium text-gray-600">Size: ${sprite.size}x${sprite.size}</p>` : ""}
        <div class="flex cursor-pointer items-center justify-center" style="width: 256px; height: 256px;">
          ${sprite.source && sprite.size ? `<img src="${sprite.source}" width="${sprite.size}" height="${sprite.size}" alt="${sprite.size}x${sprite.size}: ${sprite.prompt || ""}" class="pixelated" />` : ""}
        </div>
        ${sprite.prompt ? `<div class="bg-gradient-to-r from-amber-100 via-amber-200 to-amber-100 border border-amber-300 shadow-inner mt-2 rounded-lg p-4">
          <p class="min-w-1/2 max-w-full text-center text-sm font-medium leading-relaxed text-gray-700">${sprite.prompt}</p>
        </div>` : ""}
      `;

      // Handle fade-in
      this.spriteContainer.classList.remove("opacity-0");
      this.spriteContainer.classList.add("opacity-100");
    }, TRANSITION_TIME); // Match the CSS transition duration
  },

  handleTransition(direction) {
    if (this.transitioning) return;
    this.transitioning = true;

    // Fade out
    this.spriteContainer.classList.remove("opacity-100");
    this.spriteContainer.classList.add("opacity-0");

    setTimeout(() => {
      // Update index
      if (direction === "next") {
        this.currentIndex = (this.currentIndex + 1) % this.sprites.length;
      } else {
        this.currentIndex = this.currentIndex === 0 ? this.sprites.length - 1 : this.currentIndex - 1;
      }

      // Render the new sprite
      this.renderSprite();

      this.transitioning = false;

      // Reset auto-transition timer
      this.setupAutoTransition();
    }, TRANSITION_TIME); // Match the CSS transition duration
  },

  setupAutoTransition() {
    if (this.interval) {
      clearInterval(this.interval);
    }
    this.interval = setInterval(() => {
      if (!this.isZoomModalOpen) {
        this.handleTransition("next");
      }
    }, SLIDESHOW_INTERVAL); // Change sprite every 5 seconds
  },

  openZoomModal() {
    const sprite = this.sprites[this.currentIndex];
    if (!sprite || !sprite.source) return;

    this.zoomedImage.src = sprite.source;
    this.zoomModal.classList.remove("hidden");
    this.isZoomModalOpen = true;
    clearInterval(this.interval); // Pause auto-transition
  },

  closeZoomModal() {
    this.zoomModal.classList.add("hidden");
    this.isZoomModalOpen = false;
    this.setupAutoTransition(); // Resume auto-transition
  },

  destroyed() {
    // Clean up
    clearInterval(this.interval);
  }
};

export default SpriteGrid;
