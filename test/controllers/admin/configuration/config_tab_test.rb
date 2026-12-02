# frozen_string_literal: true

#   Copyright 2026 Australian National Botanic Gardens
#   This file is part of the NSL Editor.
#   Licensed under the Apache License, Version 2.0
require "test_helper"

# NSL-4396: the configuration is shown on a Config tab next to Results and
# Query Help, loaded into its own container, so it no longer replaces the
# search results.
class AdminConfigurationConfigTabTest < ActionDispatch::IntegrationTest
  def as_reader(&)
    sign_in_as_fake_user(username: "fred", full_name: "Fred Jones", groups: [], &)
  end

  test "the Config tab loads the configuration into its own container" do
    as_reader { get search_path }
    assert_select "li#config-tab a#config-tab-link[href=?][data-target-element=?]",
                  admin_path, "#admin-info-panel-container"
  end

  test "the configuration response only fills in the Config container" do
    as_reader { get admin_path, xhr: true }
    assert_response :success
    assert_includes response.body, "$('#admin-info-panel-container').html("
    # Showing and hiding containers, and marking the tab active, is left to
    # the tab's click handler.
    assert_not_includes response.body, "main-body-container"
    assert_not_includes response.body, "removeClass('active')"
  end

  test "the configuration table doesn't borrow the search results table id" do
    # New record rows are added to #search-results-table, so they used to
    # appear in the configuration when no search had been run.
    as_reader { get admin_path, xhr: true }
    assert_not_includes response.body, "search-results-table"
  end
end
