require "json"
require "net/http"
require "uri"

module MlService
  # Talks to the local Python FastAPI service over HTTP using Ruby's stdlib Net::HTTP.
  class HttpAdapter
    def initialize(base_url: ENV.fetch("ML_SERVICE_URL", "http://127.0.0.1:8001"))
      @base_url = base_url.chomp("/")
    end

    def detect_objects(file:, filename:, content_type:, confidence: 0.15, custom_classes: nil)
      uri = URI("#{@base_url}/detect")
      request = Net::HTTP::Post.new(uri)

      form_data = [
        [ "image", file, { filename: filename, content_type: content_type } ],
        [ "confidence", confidence.to_s ]
      ]
      if custom_classes.present?
        form_data << [ "classes", Array(custom_classes).join(",") ]
      end

      request.set_form(form_data, "multipart/form-data")
      payload = perform_request(uri, request, read_timeout: 90)

      payload.fetch("detections", []).map do |item|
        Detection.new(
          label: item.fetch("label"),
          confidence: item.fetch("confidence").to_f,
          bbox_x: item.fetch("bbox_x").to_f,
          bbox_y: item.fetch("bbox_y").to_f,
          bbox_width: item.fetch("bbox_width").to_f,
          bbox_height: item.fetch("bbox_height").to_f
        )
      end
    end

    def enrich_labels(labels, target_language:)
      uri = URI("#{@base_url}/enrich")
      request = Net::HTTP::Post.new(uri)
      request["Content-Type"] = "application/json"
      request.body = {
        labels: Array(labels),
        target_language: target_language
      }.to_json

      payload = perform_request(uri, request, read_timeout: 120)

      payload.fetch("items", []).map do |item|
        VocabularyEntry.new(
          label: item.fetch("label"),
          language_code: item.fetch("language_code"),
          translated_text: item.fetch("translated_text"),
          transliteration: item["transliteration"],
          ipa: item["ipa"],
          meaning: item["meaning"],
          example_sentence: item["example_sentence"],
          example_translation: item["example_translation"]
        )
      end
    end

    private

    def perform_request(uri, request, read_timeout:)
      response = Net::HTTP.start(
        uri.host,
        uri.port,
        use_ssl: uri.scheme == "https",
        open_timeout: 5,
        read_timeout: read_timeout
      ) { |http| http.request(request) }

      unless response.is_a?(Net::HTTPSuccess)
        detail = extract_error_detail(response.body)
        raise MlService::Error, "ML service returned HTTP #{response.code}: #{detail}"
      end

      JSON.parse(response.body)
    rescue Errno::ECONNREFUSED, SocketError, Net::OpenTimeout, Net::ReadTimeout => e
      raise MlService::Error, "Could not reach ML service at #{@base_url} (#{e.class}). Is ml_service running?"
    rescue JSON::ParserError => e
      raise MlService::Error, "Invalid JSON from ML service: #{e.message}"
    end

    def extract_error_detail(body)
      parsed = JSON.parse(body.to_s)
      parsed["detail"] || body.to_s
    rescue JSON::ParserError
      body.to_s
    end
  end
end
