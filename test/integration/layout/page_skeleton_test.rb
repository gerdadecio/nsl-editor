# frozen_string_literal: true

#   Copyright 2026 Australian National Botanic Gardens
#   This file is part of the NSL Editor.
#   Licensed under the Apache License, Version 2.0

require "test_helper"

# Checks that full pages keep the layout's skeleton: the navbar, main content,
# panel containers and footer stay where layouts/application.html.erb puts
# them.
#
# A tag left open or closed once too often in a page or search result partial
# makes the browser move the rest of the layout. In NSL-6073 the Admin page
# left a table open, so the Query Help container ended up inside the admin
# page and clicking Query Help showed a blank page.
#
# Pages are parsed with Nokogiri::HTML5, which builds the same tree a browser
# does. assert_select's default HTML4 parser recovers from bad markup
# differently, so it can miss these problems.
class LayoutPageSkeletonTest < ActionDispatch::IntegrationTest
  GROUPS = [ "login", "edit", "admin", "qa", "treebuilder", "batch-loader", "batch-reviewer" ].freeze

  # The panels the menus and tabs switch between, all in one row.
  PANEL_CONTAINERS = %w[
    search-result-container
    help-search-container
    example-search-container
    search-reports-container
    tree-reports-container
    stats-container
    all-dep-container
    batch-loader-panel-container
    help-info-panel-container
    admin-info-panel-container
  ].freeze

  # Where each element must be, as a CSS child selector ending in its id.
  SKELETON = [
    "body > #top-navbar",
    "body > #main-content",
    "#main-content > #search-result-details",
    *PANEL_CONTAINERS.map { |id| "#main-content > div.row > ##{id}" },
    "body > #footer",
  ].freeze

  REVIEW_MODE = { view_mode: ViewMode::REVIEW, view_mode_set_by_user: true }.freeze

  # [query_target, query_string]. Searches that find rows render the search
  # result partials, which is where a stray tag is most likely.
  SEARCHES_WITH_RESULTS = [
    [ "name", "a" ],
    [ "name", "a show-instances:" ],
    [ "name", "a sti:" ],
    [ "name", "a limit: 5" ],
    [ "name", "a list:" ],
    [ "name", "angophora costata show-instances:" ],
    [ "Names plus instances", "a" ],
    [ "instance", "a" ],
    [ "instance", "*" ],
    [ "reference", "a" ],
    [ "reference", "a show-instances:" ],
    [ "references, names, full synonymy", "a" ],
    [ "author", "a" ],
    [ "author", "*" ],
    [ "loader names", "a any-batch:" ],
    [ "loader names", "* any-batch:" ],
    [ "loader batches", "*" ],
    [ "batch reviews", "*" ],
    [ "batch reviewers", "*" ],
    [ "users", "*" ],
    [ "orgs", "*" ],
  ].freeze

  # Searches with no rows, a count, or an error message instead of results.
  OTHER_SEARCHES = [
    [ "name", "" ],
    [ "name", "a count:" ],
    [ "name", "a show-instances: show-profiles:" ],
    [ "name", "a show-instances: show-taxo:" ],
    [ "name", "nonsense-directive: x" ],
    [ "instance", "ref-id: 1 show-instances:" ],
    [ "references shared names", "a" ],
    [ "references accepted names", "a" ],
    [ "loader batch", "" ],
    [ "batch stacks", "" ],
    [ "bulk processing logs", "*" ],
    [ "activity", "" ],
    [ "review", "" ],
  ].freeze

  test "home and admin pages keep the layout skeleton" do
    assert_skeleton("home page", "/")
    assert_skeleton("admin page", admin_path)
    assert_skeleton("search/index", search_index_path)
  end

  test "history pages keep the layout skeleton" do
    assert_skeleton("history 2026", history_for_year_path(year: 2026))
    assert_skeleton("history 2024", history_for_year_path(year: 2024))
  end

  test "search results keep the layout skeleton" do
    failures = SEARCHES_WITH_RESULTS.flat_map do |target, query|
      label = "search #{target.inspect} #{query.inspect}"
      doc = fetch(search_path, { query_target: target, query_string: query })
      next [ "#{label}: found no rows, so the result partials weren't checked" ] if doc.css("tr.search-result").empty?

      skeleton_problems(doc).map { |problem| "#{label}: #{problem}" }
    end
    assert_empty failures, failures.join("\n")
  end

  test "searches without results keep the layout skeleton" do
    failures = OTHER_SEARCHES.flat_map do |target, query|
      doc = fetch(search_path, { query_target: target, query_string: query })
      skeleton_problems(doc).map { |problem| "search #{target.inspect} #{query.inspect}: #{problem}" }
    end
    assert_empty failures, failures.join("\n")
  end

  test "review mode pages keep the layout skeleton" do
    assert_skeleton("review mode home page", "/", session: REVIEW_MODE)
    assert_skeleton("review mode loader batches", search_path,
                    params: { query_target: "loader batches", query_string: "*" }, session: REVIEW_MODE)
  end

  private

  def fetch(path, params = {}, session: {})
    sign_in_as_fake_user(groups: GROUPS, extra_session: session) do
      get path, params: params
    end
    assert_response :success
    Nokogiri::HTML5(response.body)
  end

  def assert_skeleton(label, path, params: {}, session: {})
    problems = skeleton_problems(fetch(path, params, session: session))
    assert_empty problems, "#{label}:\n#{problems.join("\n")}"
  end

  # Returns a description of each element that is missing, repeated or out of
  # place, with the chain of parents it ended up in.
  def skeleton_problems(doc)
    SKELETON.filter_map do |selector|
      id = selector.split("#").last
      found = doc.css("##{id}")
      next if found.size == 1 && doc.css(selector).size == 1
      next "##{id} is missing" if found.empty?
      next "##{id} appears #{found.size} times" if found.size > 1

      "##{id} should be at #{selector.inspect} but is inside #{ancestry(found.first)}"
    end
  end

  def ancestry(node)
    node.ancestors.take_while { |a| a.is_a?(Nokogiri::XML::Element) }.first(6).map do |a|
      a["id"] ? "#{a.name}##{a['id']}" : a.name
    end.join(" < ")
  end
end
