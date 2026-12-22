namespace backend.Models
{
  public class User
  {
    public long Id { get; set; }
    public Guid PublicId { get; set; }
    public string Email { get; set; } = string.Empty;
    public string PasswordHash { get; set; } = string.Empty;
    public UserRole Role { get; set; } = UserRole.Member;
    public DateTime? DeletedAt { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }
    public byte[] RowVersion { get; set; } = [];

    public Profile? Profile { get; set; }
    public ICollection<Place> OwnedPlaces { get; set; } = new List<Place>();
    public ICollection<PlaceSubmission> SubmittedPlaceSubmissions { get; set; } = new List<PlaceSubmission>();
    public ICollection<PlaceSubmission> ReviewedPlaceSubmissions { get; set; } = new List<PlaceSubmission>();
    public ICollection<UserFavorite> Favorites { get; set; } = new List<UserFavorite>();
    public ICollection<UserPlaceView> PlaceViews { get; set; } = new List<UserPlaceView>();
  }
}
