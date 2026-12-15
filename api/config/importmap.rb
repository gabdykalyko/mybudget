# frozen_string_literal: true

# The site's JavaScript (ADR 0002, STANDARDS §8): Turbo and a few Stimulus
# controllers, served by Propshaft through an import map. No Node, no bundler.
pin "application"
pin "@hotwired/turbo-rails", to: "turbo.min.js"
pin "@hotwired/stimulus", to: "stimulus.min.js"
pin "@hotwired/stimulus-loading", to: "stimulus-loading.js"
pin_all_from "app/javascript/controllers", under: "controllers"
