# ひきおとし手帳

<img src="Design/Preview.png" width="96" alt="ひきおとし手帳のアイコン">

7枚のカードの引き落とし予定を月ごとに管理する、iOS 17以降向けのSwiftUIアプリです。

カードを選んで予定日と金額を入力すると、その月の合計と入力済みの枚数が更新されます。同じカードの予定を追加するには右上の「＋」を、編集や削除には登録済みの予定をタップします。日付は日本時間、金額は円単位です。記録はアプリ内のファイルに保存します。

## 起動方法

Xcodeで `Techo.xcodeproj` を開き、iPhoneシミュレータを選んで実行します。実機で使う場合は、Signing & Capabilitiesで自分のTeamと一意のBundle Identifierを設定してください。

カードの表示名は `Techo/Ledger.swift` のCardで設定できます。保存データにも表示名を使用するため、初回入力前に設定してください。

## テスト

```sh
swiftc Techo/Ledger.swift Tests/main.swift -o /tmp/techo-tests && /tmp/techo-tests
```
