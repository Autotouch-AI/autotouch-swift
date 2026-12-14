Pod::Spec.new do |s|
  s.name              = 'Autotouch'
  s.version           = '0.1.1'
  s.summary           = 'Official Swift SDK for the Autotouch AI REST API.'
  s.description       = <<-DESC
    Official async/await Swift SDK for Autotouch AI. Autotouch is the AI-first sales engagement
    platform for growing sales teams. AI agents research accounts, find verified emails and
    mobiles, build sequences and queue parallel-dialer calls. Reps approve every email and message
    before it goes out, and have the conversations. Built on Foundation with zero external
    dependencies and typed endpoints for authentication, leads, and companies.
  DESC
  s.homepage          = 'https://www.autotouch.ai'
  s.documentation_url = 'https://www.autotouch.ai/docs/api'
  s.license           = { :type => 'MIT', :file => 'LICENSE' }
  s.author            = { 'Autotouch AI' => 'support@autotouch.ai' }
  s.source            = { :git => 'https://github.com/Autotouch-AI/autotouch-swift.git', :tag => s.version.to_s }

  s.swift_version     = '5.9'

  s.ios.deployment_target     = '16.0'
  s.osx.deployment_target     = '13.0'
  s.tvos.deployment_target    = '16.0'
  s.watchos.deployment_target = '9.0'

  s.source_files      = 'Sources/Autotouch/**/*.swift'
end
