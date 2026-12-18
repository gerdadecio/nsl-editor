# frozen_string_literal: true

#   Copyright 2015 Australian National Botanic Gardens
#   This file is part of the NSL Editor.
#   Licensed under the Apache License, Version 2.0

require "test_helper"
require "minitest/mock"
require "tmpdir"

# A year's page comes from its change files: a pending entry is enough for a
# new year, a year with no entries is not found, and some years carry extras.
# The Help menu links come from the same years.
class HistoryActionsY2027Test < ActionDispatch::IntegrationTest
  test "a pending entry in a new year gives that year a page" do
    Dir.mktmpdir do |dir|
      FileUtils.mkdir_p(File.join(dir, "pending"))
      File.write(File.join(dir, "pending", "NSL-9999.yml"), <<~YAML)
        - :date: 01-January-2027
          :jira_id: '9999'
          :description: |-
            Testing: The first change of 2027
      YAML

      ChangeHistory.stub(:default_dir, dir) { get_history_for("2027") }

      assert_response :success
      assert_select "h3", /\bChanges 2027\b/
      assert_select "body", /NSL-9999.*Testing: The first change of 2027/m
    end
  end

  test "a year with no change history is not found" do
    get_history_for("2031")
    assert_response :not_found
  end

  test "2015 shows its note and 2025 its title" do
    get_history_for("2015")
    assert_response :success
    assert_select "p", /change log started in May 2015/

    get_history_for("2025")
    assert_response :success
    assert_select "h3", /Changes 2025 - 10 years of the Editor!/
  end

  test "the Help menu lists each year with dividers above 2024 and 2019" do
    sign_in_as_fake_user(username: "fred", full_name: "Fred Jones", groups: []) do
      get history_for_year_path(year: "2026")
    end
    assert_response :success
    assert_select "a[href^='/history/2026']", "Changes 2026"
    assert_select "a[title='Changes to the editor May - December 2015']", "Changes 2015"
    # The newest year follows the divider that starts the year links.
    after_divider = css_select("li.divider + li a[href^='/history/']").map(&:text)
    assert_equal [ "Changes 2026", "Changes 2024", "Changes 2019" ], after_divider
  end

  private

  def get_history_for(year)
    sign_in_as_fake_user(username: "fred", full_name: "Fred Jones", groups: []) do
      get history_for_year_path(year: year), xhr: true
    end
  end
end
