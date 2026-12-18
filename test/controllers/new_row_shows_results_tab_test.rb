# frozen_string_literal: true

#   Copyright 2026 Australian National Botanic Gardens
#   This file is part of the NSL Editor.
#   Licensed under the Apache License, Version 2.0
require "test_helper"

# NSL-6074: a new record's row goes into the search results, so each New
# response switches back to the Results tab before adding the row. Without
# this, the row was hidden if another main tab (Config, Query Help, Reports...)
# was showing, and only the form on the right appeared.
class NewRowShowsResultsTabTest < ActionDispatch::IntegrationTest
  LOADER = [ "login", "batch-loader" ].freeze

  def new_row_response(path, groups: [ "edit" ])
    sign_in_as_fake_user(username: "fred", full_name: "Fred Jones", groups: groups) do
      get path, headers: { "Accept" => "application/javascript" }, xhr: true
    end
    assert_response :success, "#{path} failed: #{response.status} #{response.body[0, 200]}"
    response.body
  end

  def assert_switches_to_results_first(body, label)
    switch = body.index("showSearchResultsTab();")
    assert switch, "#{label} should switch to the Results tab"
    insert = [ body.index("#search-results-table"), body.index("addNewRow(") ].compact.min
    assert insert, "#{label} should add a row"
    assert_operator switch, :<, insert, "#{label} should switch tabs before adding the row"
  end

  test "new name" do
    assert_switches_to_results_first(new_row_response(name_new_row_path(type: "scientific")), "name")
  end

  test "new reference" do
    assert_switches_to_results_first(new_row_response(reference_new_row_path), "reference")
  end

  test "new author" do
    assert_switches_to_results_first(new_row_response(author_new_row_path), "author")
  end

  test "new user" do
    assert_switches_to_results_first(new_row_response(user_new_row_path, groups: [ "admin" ]), "user")
  end

  test "new loader batch" do
    assert_switches_to_results_first(new_row_response(loader_batch_new_row_path, groups: LOADER), "loader batch")
  end

  test "new loader name" do
    assert_switches_to_results_first(new_row_response(loader_name_new_row_path, groups: LOADER), "loader name")
  end

  test "new loader name under an existing one" do
    loader_name = Loader::Name.first
    body = new_row_response(loader_name_new_row_here_path(id: loader_name.id), groups: LOADER)
    assert_switches_to_results_first(body, "loader name here")
  end
end
