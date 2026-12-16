import { Box, Image, Stack, Text } from '@mantine/core'
import { useState } from 'react'

type RecipeImageProps = {
  src: string | null
  height: number
}

export function RecipeImage({ src, height }: RecipeImageProps) {
  const [failedSrc, setFailedSrc] = useState<string | null>(null)

  if (!src || failedSrc === src) {
    return (
      <Box h={height} bg="gray.2" role="img" aria-label="No photo available">
        <Stack h="100%" align="center" justify="center" gap={4} c="gray.6" aria-hidden>
          <Text fz={32} lh={1}>
            🍽️
          </Text>
          <Text size="xs">No photo</Text>
        </Stack>
      </Box>
    )
  }

  return <Image src={src} h={height} fit="cover" alt="" bg="gray.2" onError={() => setFailedSrc(src)} />
}
