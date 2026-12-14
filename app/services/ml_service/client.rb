module MlService
  class Client
    def self.build
      if Rails.env.test? || ENV["ML_ADAPTER"] == "stub"
        StubAdapter.new
      else
        HttpAdapter.new
      end
    end
  end
end
