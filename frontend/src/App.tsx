import { Badge, Container, Group, Text, Title } from '@mantine/core'
import { useEffect, useState } from 'react'

type ApiStatus = 'checking' | 'ok' | 'unreachable'

function App() {
  const [apiStatus, setApiStatus] = useState<ApiStatus>('checking')

  useEffect(() => {
    fetch('/api/health')
      .then((response) => setApiStatus(response.ok ? 'ok' : 'unreachable'))
      .catch(() => setApiStatus('unreachable'))
  }, [])

  return (
    <Container size="md" py="xl">
      <Title order={1}>It's dinner time!</Title>
      <Text c="dimmed" mt="xs">
        Find recipes you can cook with what you have at home.
      </Text>
      <Group mt="lg" gap="xs">
        <Text size="sm">API:</Text>
        <Badge
          color={apiStatus === 'ok' ? 'green' : apiStatus === 'checking' ? 'gray' : 'red'}
          data-testid="api-status"
        >
          {apiStatus}
        </Badge>
      </Group>
    </Container>
  )
}

export default App
