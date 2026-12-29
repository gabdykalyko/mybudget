# frozen_string_literal: true

module Telegram
  # Handles webhook updates: /start login_<token> asks the person to confirm
  # by pressing the code their sign-in screen shows (number matching); the
  # buttons confirm or reject, and after a sign-in one more ends every
  # session. Never reads anything else people write.
  class Bot
    SITE = "https://budget.hokage.dev"

    def initialize(update)
      @update = update
    end

    def handle
      if (message = @update["message"])
        handle_message(message)
      elsif (callback = @update["callback_query"])
        handle_callback(callback)
      end
    end

    private

    def handle_message(message)
      return unless message.dig("chat", "type") == "private"

      chat_id = message.dig("chat", "id")
      token = message["text"].to_s[%r{\A/start login_([A-Za-z0-9_-]{32})\z}, 1]
      login = token && TelegramLogin.find_by(token: token)

      if login&.pending?
        ask_to_confirm(chat_id, login)
      elsif token
        say(chat_id, "⌛ Ссылка для входа устарела. Нажмите «Войти через Telegram» на сайте ещё раз.")
      else
        say(chat_id, "💰 Это бот Hokage Budget.\n\nОткройте #{SITE} и нажмите «Войти через Telegram» — я подтвержу вход без пароля.")
      end
    end

    # The right code among two decoys, in a random order: someone who only
    # forwarded the link cannot tell the person which one is theirs without
    # saying so, and a wrong press cancels the sign-in.
    def ask_to_confirm(chat_id, login)
      device = login.client_info.present? ? "\nУстройство: #{login.client_info}" : ""
      codes = ([ login.code ] + login.decoy_codes).shuffle
      Client.call("sendMessage", chat_id: chat_id,
                                 text: "🔐 Войти на budget.hokage.dev?#{device}\n\n" \
                                       "Нажмите код, который показан на экране входа.\n" \
                                       "Если вы не нажимали «Войти через Telegram» или кода перед вами нет — нажмите «Это не я».",
                                 reply_markup: { inline_keyboard: [
                                   codes.map { |code| { text: code, callback_data: "ok:#{login.token}:#{code}" } },
                                   [ { text: "❌ Это не я", callback_data: "no:#{login.token}" } ]
                                 ] })
    end

    def handle_callback(callback)
      verb, token, code = callback["data"].to_s.split(":", 3)
      text, buttons =
        if verb == "revoke"
          revoke_sessions(callback["from"])
        else
          answer_login(verb, TelegramLogin.find_by(token: token), code, callback["from"])
        end
      return unless text

      Client.call("answerCallbackQuery", callback_query_id: callback["id"])
      Client.call("editMessageText", { chat_id: callback.dig("message", "chat", "id"),
                                       message_id: callback.dig("message", "message_id"), text: text,
                                       reply_markup: buttons }.compact)
    end

    def answer_login(verb, login, code, from)
      if !login&.pending?
        "⌛ Этот вход уже не действует."
      elsif verb == "no"
        login.update!(status: "rejected")
        "❌ Вход отменён. Ваш аккаунт в безопасности."
      elsif verb == "ok" && login.code_matches?(code)
        confirm(login, from)
      elsif verb == "ok"
        login.update!(status: "rejected")
        "❌ Код не совпал, вход отменён. Если входили вы — начните заново и нажмите код с экрана входа."
      end
    end

    def confirm(login, from)
      if ENV["ALLOW_SIGNUP"] == "false" && !User.exists?(telegram_id: from["id"])
        login.update!(status: "rejected")
        return "🚫 Регистрация новых пользователей сейчас закрыта."
      end

      login.update!(user: User.from_telegram!(from, login.locale), status: "confirmed")
      [ "✅ Вход подтверждён. Вернитесь на сайт.\n\nЕсли это были не вы — завершите все сессии.",
        { inline_keyboard: [ [ { text: "🚪 Выйти на всех устройствах", callback_data: "revoke" } ] ] } ]
    end

    # The person is who Telegram says pressed the button (the webhook's
    # secret proves the update is Telegram's).
    def revoke_sessions(from)
      user = User.find_by(telegram_id: from&.dig("id"))
      return "Аккаунт не найден." unless user

      user.revoke_sessions!
      "🚪 Все сессии завершены: на сайте и в приложении нужно войти заново."
    end

    def say(chat_id, text)
      Client.call("sendMessage", chat_id: chat_id, text: text, link_preview_options: { is_disabled: true })
    end
  end
end
