## ユニットテスト書き方

- テストは pytest で書いてください。
- モデルのフィクスチャは各アプリの tests/factories.py からimportするようにしてください。
- apps/user/test_api.py を参考に書いてください
- テスト対象は target という名前のフィクチャにしてください
- Pylons 単体テストガイドライン(https://docs.pylonsproject.jp/en/latest/community/testing.html) 沿ってください
- 全てのメソッドのテストケースを書いてください
- カバレッジが100%になるようにしてください
- カバレッジに必要な、簡潔で必要十分なテストコードにしてください。冗長なテストケースを排除してください
- テストケースは3Aスタイルで書いてください
  - # arrange ---- テストの準備
  - # act ---- テスト対象の実行
  - # assert ---- 結果の検証

## 参考コード

テストケースクラス

```python
@pytest.mark.django_db
class TestEmploymentForm:
```

テスト対象

```python
def target(self):
    from employment.forms import EmploymentForm
    return EmploymentForm
```

アサーションは一つにまとめる

```python
expected = {
    "form_is_valid": False,
    "contain_errors": 'confirm_password' in form.errors,
}
actual = {
    "form_is_valid": form.is_valid(),
    "contain_errors": 'confirm_password' in form.errors,
}
assert expected == actual
```

- APIのテストケースでは res.json() と直接比較するような期待値を用意する
