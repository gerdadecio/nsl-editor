# frozen_string_literal: true

#   Copyright 2015 Australian National Botanic Gardens
#   This file is part of the NSL Editor.
#   Licensed under the Apache License, Version 2.0
require "test_helper"

# NSL-6095: the Ajax responses that update a name's tab heading put the full
# name into a JavaScript string literal. Without escape_javascript, a
# backslash in the name was dropped and a line break ended the string, so the
# rest of the response didn't run. Apostrophes were already safe, because ERB
# HTML-escapes them to &#39;.
class NamesTabHeadingEscapesFullNameTest < ActiveSupport::TestCase
  TEMPLATES = %w[
    names/update
    names/refresh/ok
    names/refresh_name_path/ok
    names/refresh_name_path/no_change
  ].freeze

  setup do
    @name = Name::AsEdited.find(names(:angophora_costata).id)
    @name.full_name = "Awkward D'Arcy back\\slash\nline break"
    @message = "Updated"
  end

  TEMPLATES.each do |template|
    test "#{template} escapes the full name in the tab heading" do
      # NamesController's renderer, so partials resolve as they do in the app.
      output = NamesController.render(template: template, formats: [ :js ],
                                      assigns: { name: @name, message: @message })
      line = output.lines.grep(/a#tab-heading/).first

      assert line, "no tab-heading line rendered"
      assert_includes line, "back\\\\slash", "backslash should be escaped for JavaScript"
      assert_includes line, "slash\\nline break", "line break should be escaped for JavaScript"
      assert_includes line, "D\\&#39;Arcy", "apostrophe should be escaped"
    end
  end
end
