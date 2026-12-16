import { Paper, Switch } from '@mantine/core'

type PantrySwitchProps = {
  checked: boolean
  onChange: (checked: boolean) => void
}

export function PantrySwitch({ checked, onChange }: PantrySwitchProps) {
  return (
    <Paper bg="gray.0" radius="md" p="sm">
      <Switch
        checked={checked}
        onChange={(event) => onChange(event.currentTarget.checked)}
        label="I have the pantry basics"
        description="Salt, pepper and spices, oil, butter, flour, sugar and water are assumed to be on hand."
        styles={{ label: { fontWeight: 500 } }}
      />
    </Paper>
  )
}
