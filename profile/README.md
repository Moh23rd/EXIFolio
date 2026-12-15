# Maker card photos

The maker card reads this file each time the page opens:

    profile/photos.json

To show a new photo on the card, open the photo on Pexels, copy the image
address, and add it to the list:

```json
{
  "photos": [
    "https://images.pexels.com/photos/1234567/pexels-photo-1234567.jpeg?auto=compress&cs=tinysrgb&w=1200"
  ]
}
```

Rules:
- Use the full `https` link that ends in `.jpg`, `.jpeg`, `.png` or `.webp`.
- The card cuts each photo to its own shape, so any size works.
- An empty list, or no network, means the card uses the photos inside the app.
- The app keeps the last list that worked, so the card still turns offline.
