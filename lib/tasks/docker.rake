# frozen_string_literal: true

# Build and push the self-contained editor image (Dockerfile.prod).
# Analogous to the dockerBuild/dockerPush Gradle tasks in living and
# nsl-services.
#
#   bundle exec rake docker:tag      # print the tag
#   bundle exec rake docker:image    # print the full image reference
#   bundle exec rake docker:build    # build locally for PLATFORM
#   bundle exec rake docker:push     # build, log in to ECR and push
#
# The file has no Rails dependencies, so it can also be run without the app
# bundle where only Ruby and rake are installed:
#
#   rake -f lib/tasks/docker.rake docker:tag
#
# Environment overrides:
#   TAG=...            full image tag (default: <appversion>-<build>-<sha7>)
#   BUILD_NUMBER=...   TeamCity build counter (default: local timestamp)
#   GIT_SHA=...        git sha (default: git rev-parse --short=7 HEAD)
#   REGISTRY=...       default 420181724456.dkr.ecr.ap-southeast-2.amazonaws.com
#   REPOSITORY=...     default nsl-editor
#   PLATFORM=...       default linux/arm64
#   REGION=...         default ap-southeast-2
#
# The image build needs .nsl/editor-r7-config.rb and
# .nsl/editor-database.yml in the build context, because production.rb loads
# the config and database.yml is ERB. The TeamCity build copies
# /home/tc/.nsl into .nsl before building; for a local build, put your .nsl
# directory in the repo root.

module EditorDocker
  ROOT = File.expand_path("../..", __dir__)
  DEFAULT_REGISTRY = "420181724456.dkr.ecr.ap-southeast-2.amazonaws.com"

  module_function

  def env_value(name)
    value = ENV[name]
    value unless value.nil? || value.empty?
  end

  def registry
    env_value("REGISTRY") || DEFAULT_REGISTRY
  end

  def repository
    env_value("REPOSITORY") || "nsl-editor"
  end

  def platform
    env_value("PLATFORM") || "linux/arm64"
  end

  def region
    env_value("REGION") || "ap-southeast-2"
  end

  def app_version
    path = File.join(ROOT, "config", "version.properties")
    File.read(path)[/^appversion=(.+)$/, 1]&.strip || "0.0.0"
  rescue Errno::ENOENT
    "0.0.0"
  end

  def build_number
    env_value("BUILD_NUMBER") || "local-#{Time.now.utc.strftime('%Y%m%d-%H%M%S')}"
  end

  def git_sha
    sha = env_value("GIT_SHA") || `git -C #{ROOT} rev-parse --short=7 HEAD 2>/dev/null`.strip
    sha.empty? ? nil : sha[0, 7]
  end

  def tag
    env_value("TAG") || [app_version, build_number, git_sha].compact.reject(&:empty?).join("-")
  end

  def image
    "#{registry}/#{repository}:#{tag}"
  end

  def check_build_context!
    missing = [
      ".nsl/editor-r7-config.rb",
      ".nsl/editor-database.yml",
      "Dockerfile.prod"
    ].reject { |path| File.file?(File.join(ROOT, path)) }

    return if missing.empty?

    abort <<~MESSAGE
      The image build needs these files in the build context:
        #{missing.map { |path| File.join(ROOT, path) }.join("\n  ")}

      The TeamCity build copies /home/tc/.nsl into .nsl before building.
      For a local build, copy your .nsl directory into #{ROOT}.
    MESSAGE
  end
end

namespace :docker do
  desc "Print the image tag"
  task :tag do
    puts EditorDocker.tag
  end

  desc "Print the full image reference"
  task :image do
    puts EditorDocker.image
  end

  desc "Refresh the ECR authentication token (valid for 12 hours)"
  task :login do
    sh "sh", "-c",
       "aws ecr get-login-password --region #{EditorDocker.region} | " \
       "docker login --username AWS --password-stdin #{EditorDocker.registry}"
  end

  desc "Build the image locally for PLATFORM"
  task :build do
    EditorDocker.check_build_context!

    sh "docker", "buildx", "build",
       "--platform", EditorDocker.platform,
       "--load",
       "--file", File.join(EditorDocker::ROOT, "Dockerfile.prod"),
       "--tag", EditorDocker.image,
       EditorDocker::ROOT

    puts "Built #{EditorDocker.image} (#{EditorDocker.platform})"
  end

  desc "Build, log in to ECR and push the image"
  task push: [:login, :build] do
    sh "docker", "push", EditorDocker.image
    puts "Pushed #{EditorDocker.image}"
  end
end
