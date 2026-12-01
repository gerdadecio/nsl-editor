# frozen_string_literal: true

#   Copyright 2015 Australian National Botanic Gardens
#   This file is part of the NSL Editor.
#   Licensed under the Apache License, Version 2.0

require "rails_helper"

# The bulk operation buttons show a "Querying stats..." or "Working...."
# message through the busy-indicator Stimulus controller.
RSpec.describe("loader/batches/bulk/_form.html.erb", type: :view) do
  subject { render partial: "loader/batches/bulk/form" }

  def busy_indicator_button(id)
    "input##{id}[data-controller='busy-indicator']" \
      "[data-action='click->busy-indicator#start']"
  end

  %w[loader-bulk-stats-submit loader-bulk-stats-refresh].each do |id|
    it "shows the querying stats message when #{id} is clicked" do
      subject
      expect(rendered).to(have_selector(
        "#{busy_indicator_button(id)}" \
        "[data-busy-indicator-message-in-value='bulk-ops-stats-container']" \
        "[data-busy-indicator-message-value='Querying stats...']" \
        "[data-busy-indicator-message-class-value='green']" \
        "[data-busy-indicator-show-value='bulk-ops-stats-container']",
        visible: :all
      ))
    end
  end

  # The message goes in the operation's own info container, which the
  # response then fills with the results.
  {
    "create-matches-batch-submit" => "create-preferred-matches-info-message-container",
    "create-instances-batch-submit" => "create-draft-instances-info-message-container",
  }.each do |id, container|
    it "shows the working message in #{container} when #{id} is clicked" do
      subject
      expect(rendered).to(have_selector(
        "#{busy_indicator_button(id)}" \
        "[data-busy-indicator-message-in-value='#{container}']" \
        "[data-busy-indicator-message-value='Working....']" \
        "[data-busy-indicator-show-value='#{container}']",
        visible: :all
      ))
      expect(rendered).to(have_selector("div##{container}.message-container", visible: :all))
    end
  end

  it "leaves the hide stats button alone" do
    subject
    expect(rendered).to(have_selector("input#loader-bulk-stats-hide", visible: :all))
    expect(rendered).not_to(have_selector("input#loader-bulk-stats-hide[data-controller]", visible: :all))
  end
end
