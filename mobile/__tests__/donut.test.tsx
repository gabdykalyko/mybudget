import { render, screen } from "@testing-library/react-native"

import { Donut } from "../components/charts/Donut"

const slices = [{ key: "a", value: 1, color: "#000000" }, { key: "b", value: 1, color: "#000001" }]

const opacities = () =>
  screen.root!.queryAll((node) => node.props.fillOpacity !== undefined).map((node) => Number(node.props.fillOpacity))

it("leaves only the chosen slice solid", async () => {
  await render(<Donut label="x" slices={slices} selected="b" />)
  expect([...new Set(opacities())].sort()).toEqual([0.2, 1])
})

it("keeps every slice solid when nothing is chosen", async () => {
  await render(<Donut label="x" slices={slices} />)
  expect(new Set(opacities())).toEqual(new Set([1]))
})
