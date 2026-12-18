# frozen_string_literal: true

#   Copyright 2015 Australian National Botanic Gardens
#
#   This file is part of the NSL Editor.
#
#   Licensed under the Apache License, Version 2.0 (the "License");
#   you may not use this file except in compliance with the License.
#   You may obtain a copy of the License at
#
#   http://www.apache.org/licenses/LICENSE-2.0
#
#   Unless required by applicable law or agreed to in writing, software
#   distributed under the License is distributed on an "AS IS" BASIS,
#   WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
#   See the License for the specific language governing permissions and
#   limitations under the License.

#   Record significant changes and let users read about them.
#   The year's entries are its pending files (config/history/pending/) followed
#   by config/history/changes-<year>.yml. See ChangeHistory.
class History
  # One-off extras for particular years: a page title, a note under it, a
  # Help menu link title, or a menu divider above the year's link.
  EXTRAS = {
    2015 => { note: "The system was implemented in January 2015 and the change log started in May 2015.",
              link_title: "Changes to the editor May - December 2015", },
    2019 => { divider_before: true },
    2024 => { divider_before: true },
    2025 => { title: "2025 - 10 years of the Editor!" },
  }.freeze

  def self.changes(year)
    ChangeHistory.changes(year)
  end

  # The Help menu asks on every page. Outside development and test the change
  # files only change with a deploy, so read them once.
  def self.years
    return ChangeHistory.years if Rails.env.local?

    @years ||= ChangeHistory.years
  end

  def self.extras(year)
    EXTRAS.fetch(year.to_i, {})
  end
end
