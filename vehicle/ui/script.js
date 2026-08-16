/*
 * @SEED_LICENSE_HEADER
 * Copyright (c) 2025 SEED Project. All rights reserved.
 *
 * This software is proprietary and confidential.
 * Unauthorized copying of this file, via any medium is strictly prohibited.
 * Use is subject to license terms and written authorization from SLANTING STUDIOS.
*/

let swapSeatEnabled = false;
document.addEventListener("keydown", (e) => {
  if (!swapSeatEnabled) return;
  if (e.key !== "Escape") return;

  window.postMessage({
    action: "close"
  })
})

$(function () {
	window.addEventListener("message", event => {
		const data = event.data;

    if (data.action === "swapSeat") {
			const swapSeatContainer = $('#swapseat-container');
			swapSeatContainer.stop(false, true);

      swapSeatEnabled = data.state;
			if (data.state === true) {
				swapSeatContainer.css('display', 'flex');
				swapSeatContainer.empty();

				for (let i = 1; i <= data.numberOfSeats; i++) {
					const btnSeat = $('<button></button>')
						.addClass('seat')
						.attr('id', 'seat-' + i)
						.text('Siège ' + i)
						.click(function() {
							$('.seat').prop('disabled', true);

							$(this).html('<div class="spinner-container"><div class="spinner"></div></div>');

							window.postMessage({ action: 'selectSeat', seat: i })
						});

					swapSeatContainer.append(btnSeat);
				}

				swapSeatContainer.animate({
					bottom: "25%",
					opacity: "1.0"
				}, 400);
			} else {
				swapSeatContainer.animate({
					bottom: "-50%",
					opacity: "0.0"
				}, 400, () => swapSeatContainer.css('display', 'none'));
			}
    }

		// Show HUD when player enter a vehicle
		if (data.showHud) {
			$('.huds').fadeIn();
		} else if (data.showHud === false) {
			$('.huds').fadeOut();
		}

		// Speed
		if (typeof data.speedKmh == "number") {
			let html = $('.speedometer > .text > .speed');
			setProgress(data.speedKmh / 220 * 100, '.progress-speed');
			html.text(data.speedKmh);
		}

		// Fuel
		if (typeof data.fuel == "number") {
			if (typeof data.maxFuel == "number") {
				setProgress(data.fuel / data.maxFuel * 100, '.progress-fuel');
			}

			if (data.fuel <= 20) {
				$('.progress-fuel').addClass('orangeStroke');
			}

			if (data.fuel <= 10) {
				$('.progress-fuel').removeClass('orangeStroke');
				$('.progress-fuel').addClass('redStroke');
			}
		}

		// Lights states
		if (data.lightsOn) {
			$('.feu-position').addClass('active');
		}

		if (data.lightsOn === false) {
			$('.feu-position').removeClass('active');
		}

		if (data.highbeamsOn) {
			$('.feu-route').addClass('active');
		}

		if (data.highbeamsOn === false) {
			$('.feu-route').removeClass('active');
		}

		if (data.leftIndicatorLight) {
			$('.clignotant-gauche').addClass('active');
		}

		if (data.leftIndicatorLight === false) {
			$('.clignotant-gauche').removeClass('active');
		}

		if (data.rightIndicatorLight) {
			$('.clignotant-droite').addClass('active');
		}

		if (data.rightIndicatorLight === false) {
			$('.clignotant-droite').removeClass('active');
		}
	});

	// Functions
	function setProgress(percent, element) {
		let circle = document.querySelector(element);
		const circumference = circle.r.baseVal.value * 2 * Math.PI;

		circle.style.strokeDasharray = `${circumference} ${circumference}`;
		circle.style.strokeDashoffset = `${circumference}`;

		const offset = circumference - ((-percent * 73) / 100) / 100 * circumference;
		circle.style.strokeDashoffset = -offset;
	}
});
