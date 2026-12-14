require "test_helper"

class SavedWordsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @lesson = Lesson.new(target_language: "ja")
    @lesson.image.attach(
      io: StringIO.new("fake-png-content"),
      filename: "kitchen.png",
      content_type: "image/png"
    )
    @lesson.save!
    Lessons::Processor.new(@lesson).call
    @translation = @lesson.detected_objects.find_by!(label: "cup").translation_for("ja")
  end

  test "saves, reviews, lists, and deletes a vocabulary word" do
    assert_difference("SavedWord.count", 1) do
      post saved_words_url(translation_id: @translation.id)
    end
    assert_redirected_to lesson_url(@lesson, language: "ja")

    saved_word = SavedWord.last

    get saved_words_url
    assert_response :success
    assert_select ".vocab-word", text: "カップ"

    patch review_saved_word_url(saved_word)
    assert_redirected_to saved_words_url
    assert_equal 1, saved_word.reload.review_count

    assert_difference("SavedWord.count", -1) do
      delete saved_word_url(saved_word)
    end
  end
end
