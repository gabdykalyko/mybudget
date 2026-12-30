import { signInBody } from "../lib/signIn"

it("sends the app's language with a sign-in, when it is one the API knows", () => {
  for (const locale of ["ru", "kk", "en"]) {
    expect(signInBody("t", "s", locale)).toEqual({ token: "t", secret: "s", locale })
  }
  expect(signInBody("t", "s", "de")).toEqual({ token: "t", secret: "s" })
  expect(signInBody("t", "s", undefined)).toEqual({ token: "t", secret: "s" })
})
