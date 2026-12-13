# frozen_string_literal: true

module Telegram
  # Handles webhook updates: /start login_<token> asks the person to confirm,
  # the buttons confirm or reject. Never reads anything else people write.
  class Bot
    SITE = 'https://budget.hokage.dev'

    def initialize(update)
      @update = update
    end

    def handle
      if (message = @update['message'])
        handle_message(message)
      elsif (callback = @update['callback_query'])
        handle_callback(callback)
      end
    end

    private

    def handle_message(message)
      return unless message.dig('chat', 'type') == 'private'

      chat_id = message.dig('chat', 'id')
      token = message['text'].to_s[%r{\A/start (?:login|link)_([A-Za-z0-9_-]{32})\z}, 1]
      login = token && TelegramLogin.find_by(token: token)

      if login&.pending?
        ask_to_confirm(chat_id, login)
      elsif token
        say(chat_id, '⌛ Ссылка для входа устарела. Нажмите «Войти через Telegram» на сайте ещё раз.')
      else
        say(chat_id, "💰 Это бот Hokage Budget.\n\nОткройте #{SITE} и нажмите «Войти через Telegram» — я подтвержу вход без пароля.")
      end
    end

    def ask_to_confirm(chat_id, login)
      action = login.purpose == 'link' ? "Привязать этот Telegram к аккаунту #{login.user.name}?" : 'Войти на budget.hokage.dev?'
      device = login.client_info.present? ? "\nУстройство: #{login.client_info}" : ''
      Client.call('sendMessage', chat_id: chat_id,
                                 text: "🔐 #{action}#{device}\n\nЕсли вы не нажимали «Войти через Telegram» — нажмите «Это не я».",
                                 reply_markup: { inline_keyboard: [[
                                   { text: '✅ Подтвердить', callback_data: "ok:#{login.token}" },
                                   { text: '❌ Это не я', callback_data: "no:#{login.token}" }
                                 ]] })
    end

    def handle_callback(callback)
      verb, token = callback['data'].to_s.split(':', 2)
      login = TelegramLogin.find_by(token: token)
      text =
        if !login&.pending?
          '⌛ Этот вход уже не действует.'
        elsif verb == 'no'
          login.update!(status: 'rejected')
          '❌ Вход отменён. Ваш аккаунт в безопасности.'
        elsif verb == 'ok'
          confirm(login, callback['from'])
        end
      return unless text

      Client.call('answerCallbackQuery', callback_query_id: callback['id'])
      Client.call('editMessageText', chat_id: callback.dig('message', 'chat', 'id'),
                                     message_id: callback.dig('message', 'message_id'), text: text)
    end

    def confirm(login, from)
      if login.purpose == 'link'
        owner = User.find_by(telegram_id: from['id'])
        return '⚠️ Этот Telegram уже привязан к другому аккаунту.' if owner && owner != login.user

        login.user.update!(telegram_id: from['id'], telegram_username: from['username'])
        login.update!(status: 'confirmed')
        '✅ Telegram привязан. Теперь можно входить без пароля.'
      else
        if ENV['ALLOW_SIGNUP'] == 'false' && !User.exists?(telegram_id: from['id'])
          login.update!(status: 'rejected')
          return '🚫 Регистрация новых пользователей сейчас закрыта.'
        end

        login.update!(user: User.from_telegram!(from), status: 'confirmed')
        '✅ Вход подтверждён. Вернитесь на сайт.'
      end
    end

    def say(chat_id, text)
      Client.call('sendMessage', chat_id: chat_id, text: text, link_preview_options: { is_disabled: true })
    end
  end
end
