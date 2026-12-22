# frozen_string_literal: true

#   Copyright 2015 Australian National Botanic Gardens
#   This file is part of the NSL Editor.
#   Licensed under the Apache License, Version 2.0

require "test_helper"

# The CSP report-uri must include the path the Editor is mounted at
# (/nsl/editor), or browsers post their reports to /csp-report and get a 404.
class ContentSecurityPolicyReportUriTest < ActionDispatch::IntegrationTest
  test "report-uri is /csp-report when not mounted under a path" do
    get ping_service_path
    assert_equal "/csp-report", report_uri
  end

  test "report-uri includes the mount path" do
    get ping_service_path, env: { "SCRIPT_NAME" => "/nsl/editor" }
    assert_response :success
    assert_equal "/nsl/editor/csp-report", report_uri
  end

  test "report-uri includes the mount path when there is no controller" do
    request = ActionDispatch::Request.new(
      Rack::MockRequest.env_for("/anything", "SCRIPT_NAME" => "/nsl/editor")
    )
    policy = Rails.application.config.content_security_policy.build(request)
    assert_includes policy, "report-uri /nsl/editor/csp-report"
  end

  private

  def report_uri
    policy = response.headers["Content-Security-Policy-Report-Only"]
    policy[/report-uri (\S+?)(;|\z)/, 1]
  end
end
