import RGBQuant from "../../vendor/rgbquant/rgbquant.js";

const DEFAULT_PIXEL_SIZE = 512;
const DEFAULT_COLOR_COUNT = 16;

const PixelCanvas = {
  mounted() {
    this.imageUrl = this.el.dataset.imageUrl;
    this.pixelSize = DEFAULT_PIXEL_SIZE; // Default pixel resolution
    this.colorCount = DEFAULT_COLOR_COUNT; // Default color count
    this.displaySize = this.calculateDisplaySize();

    // Update canvas size on window resize
    window.addEventListener("resize", () => {
      this.handleResize();
    });

    // Main canvas
    this.setupCanvas();

    // Initialize Zoom Variables and Event Flags
    this.zoomLevel = 1;
    this.maxZoom = 10;
    this.minZoom = 0.1;
    this.isDragging = false;
    this.lastPosX = 0;
    this.lastPosY = 0;

    if (this.imageUrl) {
      this.loadImage();
    }

    this.setupEventListeners();
  },

  updated() {
    const newImageUrl = this.el.dataset.imageUrl;
    if (this.imageUrl !== newImageUrl) {
      this.imageUrl = newImageUrl;
      this.loadImage();
    }
  },

  loadImage() {
    const maxRetries = 3;
    let retryCount = 0;

    const attemptLoad = () => {
      fabric.util.loadImage(
        this.imageUrl,
        (img) => {
          if (!img) {
            console.error("Failed to load image");
            if (retryCount < maxRetries) {
              retryCount++;
              console.log(`Retrying image load attempt ${retryCount}...`);
              setTimeout(attemptLoad, 1000);
              return;
            }
            return;
          }

          // Create a new fabric.Image instance with the loaded HTML Image element
          this.originalImage = new fabric.Image(img, {
            objectCaching: false,
          });
          this.updateImageSize();
        },
        null, // options
        { crossOrigin: "anonymous" },
      );
    };

    attemptLoad();
  },

  setupCanvas() {
    const canvasDiv = document.getElementById("canvas-div");
    const isMobile = window.innerWidth < 768;

    // Calculate mobile-friendly size
    if (isMobile) {
      this.displaySize = Math.min(window.innerWidth - 32, DEFAULT_PIXEL_SIZE);
    }

    if (canvasDiv) {
      // Set explicit dimensions
      canvasDiv.style.width = `${this.displaySize}px`;
      canvasDiv.style.height = `${this.displaySize}px`;
    }

    // Always destroy and recreate canvas on setup
    if (this.canvas) {
      this.canvas.dispose();
    }

    this.canvas = new fabric.Canvas(this.el, {
      width: this.displaySize,
      height: this.displaySize,
      backgroundColor: "#2D3748",
      selection: false,
      preserveObjectStacking: true,
    });

    // Disable image smoothing
    this.canvas.contextContainer.imageSmoothingEnabled = false;
    this.canvas.contextTop.imageSmoothingEnabled = false;
  },

  // Renders the displayed image at its true pixel size, with smoothing off,
  // and returns it as a PNG data URL.
  renderToDataUrl() {
    const img = this.canvas.getObjects("image")[0];
    if (!img) return null;

    const offscreenCanvas = document.createElement("canvas");
    offscreenCanvas.width = this.pixelSize;
    offscreenCanvas.height = this.pixelSize;
    const offscreenCtx = offscreenCanvas.getContext("2d");
    offscreenCtx.imageSmoothingEnabled = false;
    offscreenCtx.drawImage(img.getElement(), 0, 0, this.pixelSize, this.pixelSize);

    return offscreenCanvas.toDataURL("image/png");
  },

  setupEventListeners() {
    // Declare variables properly
    const form = document.getElementById("configuration-form");
    const size = document.getElementById("size");
    const max_colors = document.getElementById("max-colors");

    if (form && size && max_colors) {
      // Client-side image configuration event
      window.addEventListener("configure-image", (_) => {
        if (!this.imageUrl) return;

        const newSize = parseInt(size.value, 10);
        if (!isNaN(newSize)) {
          this.pixelSize = newSize;
        } else {
          this.pixelSize = DEFAULT_PIXEL_SIZE;
        }

        const newColorCount = parseInt(max_colors.value, 10);
        if (!isNaN(newColorCount)) {
          this.colorCount = newColorCount;
        } else {
          this.colorCount = DEFAULT_COLOR_COUNT;
        }

        this.updateImageSize();
      });

      // Save the current image (at its pixel size and palette) as a new version
      this.el.addEventListener("save_version", () => {
        const dataUrl = this.renderToDataUrl();
        if (!dataUrl) return;

        this.pushEvent("save_version", {
          image_data_url: dataUrl,
          height: this.pixelSize,
          width: this.pixelSize,
          color_count: this.colorCount,
        });
      });

      // Download the current image as a PNG without saving it
      this.el.addEventListener("download_sprite", () => {
        const dataUrl = this.renderToDataUrl();
        if (!dataUrl) return;

        const link = document.createElement("a");
        link.href = dataUrl;
        link.download = `sprite-${this.pixelSize}px-${this.colorCount}colors.png`;
        link.click();
      });
    } else {
      console.error("Form elements not found. Event listeners not set up.");
    }

    // Zoom control buttons
    const zoomInButton = document.getElementById("zoom-in-btn");
    const zoomOutButton = document.getElementById("zoom-out-btn");
    const resetZoomButton = document.getElementById("reset-zoom-btn");

    if (zoomInButton) {
      zoomInButton.addEventListener("click", () => this.zoomIn());
    }

    if (zoomOutButton) {
      zoomOutButton.addEventListener("click", () => this.zoomOut());
    }

    if (resetZoomButton) {
      resetZoomButton.addEventListener("click", () => this.resetZoom());
    }

    // Add mouse wheel zoom
    this.canvas.on("mouse:wheel", (opt) => {
      let delta = opt.e.deltaY;
      let pointer = this.canvas.getPointer(opt.e);
      let zoom = this.canvas.getZoom();
      zoom *= 0.999 ** delta;
      if (zoom > this.maxZoom) zoom = this.maxZoom;
      if (zoom < this.minZoom) zoom = this.minZoom;
      this.canvas.zoomToPoint({ x: opt.e.offsetX, y: opt.e.offsetY }, zoom);
      opt.e.preventDefault();
      opt.e.stopPropagation();
    });

    // Enable panning
    this.canvas.on("mouse:down", (opt) => {
      let evt = opt.e;
      if (evt.altKey === true || evt.ctrlKey === true || evt.button === 1) {
        this.isDragging = true;
        this.canvas.selection = false;
        this.lastPosX = evt.clientX;
        this.lastPosY = evt.clientY;
      }
    });

    this.canvas.on("mouse:move", (opt) => {
      if (this.isDragging) {
        let e = opt.e;
        let vpt = this.canvas.viewportTransform;
        vpt[4] += e.clientX - this.lastPosX;
        vpt[5] += e.clientY - this.lastPosY;
        this.canvas.requestRenderAll();
        this.lastPosX = e.clientX;
        this.lastPosY = e.clientY;
      }
    });

    this.canvas.on("mouse:up", () => {
      this.isDragging = false;
      this.canvas.selection = true;
    });

    // Add touch events for mobile
    let lastDistance = 0;

    this.canvas.on("touchstart", (opt) => {
      if (opt.e.touches.length === 2) {
        lastDistance = this.getTouchDistance(opt.e.touches);
      }
    });

    this.canvas.on("touchmove", (opt) => {
      const touches = opt.e.touches;

      if (touches.length === 2) {
        const distance = this.getTouchDistance(touches);
        const change = distance - lastDistance;

        if (Math.abs(change) > 5) {
          const zoom = this.canvas.getZoom();
          const newZoom = zoom * (1 + (change > 0 ? 0.05 : -0.05));

          if (newZoom >= this.minZoom && newZoom <= this.maxZoom) {
            const center = {
              x: (touches[0].clientX + touches[1].clientX) / 2,
              y: (touches[0].clientY + touches[1].clientY) / 2,
            };

            this.canvas.zoomToPoint(
              new fabric.Point(center.x, center.y),
              newZoom,
            );
          }

          lastDistance = distance;
        }

        opt.e.preventDefault();
      }
    });
  },

  updateImageSize() {
    if (!this.originalImage) {
      console.error("No original image available");
      return;
    }

    const pixelSize = this.pixelSize;
    const maxColors =
      parseInt(document.getElementById("max-colors").value, 10) || 16;
    const imgElement = this.originalImage.getElement();

    try {
      // Create an off-screen canvas to resize the image
      const offscreenCanvas = document.createElement("canvas");
      offscreenCanvas.width = pixelSize;
      offscreenCanvas.height = pixelSize;
      const offscreenCtx = offscreenCanvas.getContext("2d");

      if (!offscreenCtx) {
        console.error("Failed to get offscreen context");
        return;
      }

      offscreenCtx.imageSmoothingEnabled = false;

      try {
        offscreenCtx.drawImage(imgElement, 0, 0, pixelSize, pixelSize);
      } catch (e) {
        console.error("Error drawing image:", e);
        return;
      }
      // Get image data for quantization
      const imageData = offscreenCtx.getImageData(0, 0, pixelSize, pixelSize);
      // Create RGBQuant instance
      const quant = new RGBQuant({
        colors: maxColors,
        method: 2, // 2 is binary-tree quantization
        initColors: 4096, // maximum number of colors to start with
      });
      // Add image to quantizer
      quant.sample(imageData.data);
      // Get reduced palette
      const palette = quant.palette();
      // Quantize the image
      const quantizedPixels = quant.reduce(imageData.data);
      // Create new ImageData with quantized pixels
      const newImageData = new ImageData(
        new Uint8ClampedArray(quantizedPixels),
        pixelSize,
        pixelSize,
      );
      // Put the quantized image back on the canvas
      offscreenCtx.putImageData(newImageData, 0, 0);
      // Get the final data URL
      const dataUrl = offscreenCanvas.toDataURL();

      // Update the main canvas with the quantized image
      this.updateMainCanvas(dataUrl, pixelSize);
    } catch (e) {
      console.error("Error in updateImageSize:", e);
    }
  },

  updateMainCanvas(dataUrl, pixelSize) {
    const isMobile = window.innerWidth < 768;

    fabric.Image.fromURL(
      dataUrl,
      (img) => {
        if (!img) {
          console.error("Failed to create fabric image from data URL");
          return;
        }

        // Always scale to fit the display size first
        const scale = this.displaySize / pixelSize;

        try {
          img.set({
            originX: "center",
            originY: "center",
            selectable: false,
            scaleX: scale,
            scaleY: scale,
          });

          this.canvas.clear();
          this.canvas.add(img);
          this.canvas.centerObject(img);

          // Calculate zoom based on selected pixel size
          // This will make smaller sizes appear smaller
          const baseZoom = pixelSize / DEFAULT_PIXEL_SIZE;
          const mobileAdjustment = isMobile
            ? Math.min(1, this.displaySize / DEFAULT_PIXEL_SIZE)
            : 1;
          const zoomLevel = baseZoom * mobileAdjustment;

          this.canvas.setViewportTransform([1, 0, 0, 1, 0, 0]);
          this.canvas.zoomToPoint(
            new fabric.Point(this.canvas.width / 2, this.canvas.height / 2),
            zoomLevel,
          );

          // Ensure proper canvas dimensions
          this.canvas.setDimensions({
            width: this.displaySize,
            height: this.displaySize,
          });

          this.canvas.renderAll();
        } catch (e) {
          console.error("Error updating canvas:", e);
        }
      },
      { crossOrigin: "anonymous" },
    );
  },

  calculateDisplaySize() {
    const container = document.querySelector(".container");
    const containerWidth = container.clientWidth;
    const windowWidth = window.innerWidth;
    const padding = 32;

    // For mobile devices
    if (windowWidth < 768) {
      // Use 90% of the available width, but not more than DEFAULT_PIXEL_SIZE
      const mobileSize = Math.min(containerWidth - padding, DEFAULT_PIXEL_SIZE);
      return mobileSize;
    }

    return DEFAULT_PIXEL_SIZE;
  },

  handleResize() {
    const newDisplaySize = this.calculateDisplaySize();
    if (newDisplaySize !== this.displaySize) {
      this.displaySize = newDisplaySize;
      this.setupCanvas();
      if (this.imageUrl) {
        this.updateImageSize();
      }
    }
  },

  resetZoom() {
    const baseZoom = this.pixelSize / DEFAULT_PIXEL_SIZE;
    const isMobile = window.innerWidth < 768;
    const mobileAdjustment = isMobile
      ? Math.min(1, this.displaySize / DEFAULT_PIXEL_SIZE)
      : 1;
    const zoomLevel = baseZoom * mobileAdjustment;

    this.canvas.setViewportTransform([1, 0, 0, 1, 0, 0]);
    this.canvas.zoomToPoint(
      new fabric.Point(this.canvas.width / 2, this.canvas.height / 2),
      zoomLevel,
    );
  },

  zoomIn() {
    let zoom = this.canvas.getZoom();
    zoom = Math.min(zoom * 1.1, this.maxZoom);
    this.canvas.zoomToPoint(
      new fabric.Point(this.canvas.width / 2, this.canvas.height / 2),
      zoom,
    );
  },

  zoomOut() {
    let zoom = this.canvas.getZoom();
    zoom = Math.max(zoom * 0.9, this.minZoom);
    this.canvas.zoomToPoint(
      new fabric.Point(this.canvas.width / 2, this.canvas.height / 2),
      zoom,
    );
  },
};

export default PixelCanvas;
