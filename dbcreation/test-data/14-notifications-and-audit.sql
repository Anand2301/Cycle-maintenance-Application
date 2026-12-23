-- =============================================================================
-- 14-notifications-and-audit.sql: 30 TicketFeedback, 60 NotificationLogs, 40 AuditLogs
-- =============================================================================

BEGIN;

INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('32a085da-f286-577d-84e2-ebea313a366c', '9180abd2-114a-5d95-abd4-7c8e097a057a', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 4, 4, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('c3360856-d6ef-5910-8747-a0b32edd5efa', '4ddf9322-6dcc-55d5-8122-5230df84e035', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 5, 5, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('210d6639-0d16-5658-b608-24877bf48989', '7b340474-0310-5cdb-97f9-a77f36d6cbb9', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 5, 5, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('f4593a47-68a4-5fbf-a926-fef06c4d7c73', '8207fa31-4ec5-5f5d-897a-a2a3925305c1', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 4, 4, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('98cbc47c-75fa-5bf7-b362-b70c50a66b44', 'f131e73d-4c31-50f1-830c-54a710f654fd', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 5, 5, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('cb5f4f80-cd01-5459-8ca8-6725588bd4d7', 'cac47380-f016-5fad-bca4-01f448305d41', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 5, 5, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('dd64199f-56d7-5208-94e0-bb977e260149', 'de6777c1-5e79-5b1c-bf82-a7411e951e2b', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 4, 4, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('274ef164-c34c-5a21-924d-d088757eb9a8', 'a30699c9-3043-5c27-bdab-96ee01d7e771', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 5, 5, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('88d409ce-1a98-5fa2-903b-693d1313f34f', '5695fbc7-2388-575e-aca8-781b547ec4db', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 5, 5, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('5ec852c3-d2e2-5ac5-9a9b-02c8e45709dd', 'ed8bae3e-4df8-5f27-b6fd-8133c16c09bd', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 4, 4, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('3853735b-969d-5bf7-9aa8-fc07af394d38', 'afbc5b5f-f708-50e2-8744-cdb1790e8e5a', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 5, 5, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('101621c5-5a2c-51a2-a314-e317db2be26a', 'b306fadd-d8cb-50aa-a7ff-30e41bdf58b6', 'f9f1273d-e868-53e8-a423-d318c71b7bac', 5, 5, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('349dfe0f-d18a-5c0c-ae98-38d1d4540a45', 'a2b9510b-f557-5503-9065-fbdb52c26821', 'f9f1273d-e868-53e8-a423-d318c71b7bac', 4, 4, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('56b514f8-b50c-5653-a939-5ca30f574aa7', '24f71e42-3db3-579c-b209-95c3134fea51', 'f9f1273d-e868-53e8-a423-d318c71b7bac', 5, 5, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('d978a5db-a5bf-5f5d-ae47-2079f5893722', '7dce4a41-91de-572d-bb26-92b205a0c404', 'f9f1273d-e868-53e8-a423-d318c71b7bac', 5, 5, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('82e879a6-d2f7-50fe-97d0-1fb9caba2a4b', 'aa44ee09-a319-53d1-89e8-8a0ff30ae86d', '65c5a851-86db-562d-ae79-121047a7746c', 4, 4, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('22fda9f1-7480-5976-9723-dc55e42b7948', '8078c4a9-3263-52fd-ac5e-735b57552692', '65c5a851-86db-562d-ae79-121047a7746c', 5, 5, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('60e55af4-9a05-5894-929a-5920f00904cc', 'ab83ba46-68ec-5da1-934a-38aaabcb2aa0', '65c5a851-86db-562d-ae79-121047a7746c', 5, 5, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('77b9b1b6-8985-5f6f-a044-05bfb49a7b93', '16139a29-dec1-5986-9d35-fe3a4726fc70', '763754b3-0e47-597d-b76f-fab229bd1477', 4, 4, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('875ac018-cea4-51cc-b400-338641c96474', 'd6324627-50bb-50ce-bbbf-6066eac1641f', '763754b3-0e47-597d-b76f-fab229bd1477', 5, 5, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('428191d2-24b1-5944-9892-3768d1f5a108', 'fff0d2f3-ff0c-5b35-9e5c-f077abc9fd25', '763754b3-0e47-597d-b76f-fab229bd1477', 5, 5, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('3a20c0fd-7c44-5031-a283-b93d3636330f', '4e448c26-dfc5-5356-ad8a-a5a141b6b119', 'f85c3328-b719-54de-8031-5974c928d885', 4, 4, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('e701c976-78ee-5977-892b-3f75601efc7c', 'ca191e08-8030-5bb6-bba6-b4ef1bfef0cf', 'f85c3328-b719-54de-8031-5974c928d885', 5, 5, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('1719ea29-4db5-5491-84c8-22c793f5a7e0', '645d94c9-dc42-59b9-af23-08d7ee65b40b', 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', 5, 5, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('0c364bbf-510d-5a07-b167-13e40bc15670', 'e57263b5-74e8-55e0-971d-20d7421cf6de', 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', 4, 4, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('83514c15-2f3f-5533-8c8e-d568c0d5f57f', '613b2d52-a012-57bd-a29e-c295c45e53ef', 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', 5, 5, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('10ea8fac-b6ec-5f92-8403-d46c6a40b8a0', '4b82fc2f-5864-520c-9c42-c0f5d9e12153', '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', 5, 5, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('79b48519-c2f1-51e8-b9d6-8c406ca3b367', 'b8e3bfd2-04c9-575a-8a32-350e1820308c', '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', 4, 4, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('3124a4c9-18a3-57a6-8257-f43c2448eebf', '0720f436-a4df-5641-9865-19eb6c9261a0', 'eb015660-48de-5cf9-8a71-db8e063245d2', 5, 5, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.TicketFeedback (Id, TicketId, CustomerId, OverallRating, TechnicianRating, Comments, CreatedAt)
VALUES ('33feced3-b16f-5f7e-a49e-73e80f64931f', 'f7c7f299-2697-5d98-af44-83f66bdfd9d7', 'eb015660-48de-5cf9-8a71-db8e063245d2', 5, 5, 'Smooth shifting and crisp braking after service.', '2026-12-10T18:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('88948906-ce27-54fa-93a4-8a7d1fed1e57', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', '9180abd2-114a-5d95-abd4-7c8e097a057a', 'in-portal', 'PushNotification', 'TicketCreated', 'Freewheel Update: TicketCreated', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('efa52094-e1bf-512c-91ac-8ddce1bb0461', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', '4ddf9322-6dcc-55d5-8122-5230df84e035', 'in-portal', 'PushNotification', 'StatusUpdated', 'Freewheel Update: StatusUpdated', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('7a75930a-d6f5-5cfe-b058-bc2a6ad5c927', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', '7b340474-0310-5cdb-97f9-a77f36d6cbb9', 'in-portal', 'PushNotification', 'ServiceCompleted', 'Freewheel Update: ServiceCompleted', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('8bb0fc07-6968-5ffb-bb65-15136fd3dd1f', 'f9f1273d-e868-53e8-a423-d318c71b7bac', '8207fa31-4ec5-5f5d-897a-a2a3925305c1', 'in-portal', 'PushNotification', 'InvoiceAvailable', 'Freewheel Update: InvoiceAvailable', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('1963c43c-ff04-5732-a91e-5df43fc38815', '65c5a851-86db-562d-ae79-121047a7746c', 'f131e73d-4c31-50f1-830c-54a710f654fd', 'in-portal', 'PushNotification', 'ServiceReminder3Day', 'Freewheel Update: ServiceReminder3Day', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('39cd7aa3-063b-56f0-a4b7-5408d91dac7b', '763754b3-0e47-597d-b76f-fab229bd1477', 'cac47380-f016-5fad-bca4-01f448305d41', 'in-portal', 'PushNotification', 'TicketCreated', 'Freewheel Update: TicketCreated', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('bd07a879-0aaa-555c-be0d-89fee783a19e', 'f85c3328-b719-54de-8031-5974c928d885', 'de6777c1-5e79-5b1c-bf82-a7411e951e2b', 'in-portal', 'PushNotification', 'StatusUpdated', 'Freewheel Update: StatusUpdated', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('6eb2604a-e911-55e3-8312-b7fef63a98dd', 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', 'a30699c9-3043-5c27-bdab-96ee01d7e771', 'in-portal', 'PushNotification', 'ServiceCompleted', 'Freewheel Update: ServiceCompleted', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('4a5aee73-5d7f-5bdf-abb2-c893beda3e33', '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '5695fbc7-2388-575e-aca8-781b547ec4db', 'in-portal', 'PushNotification', 'InvoiceAvailable', 'Freewheel Update: InvoiceAvailable', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('ca735ceb-dfc2-5dfb-973e-77cd4cb5d526', 'eb015660-48de-5cf9-8a71-db8e063245d2', 'ed8bae3e-4df8-5f27-b6fd-8133c16c09bd', 'in-portal', 'PushNotification', 'ServiceReminder3Day', 'Freewheel Update: ServiceReminder3Day', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('e62c4be1-0384-5df6-a706-41e1c82fce44', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'afbc5b5f-f708-50e2-8744-cdb1790e8e5a', 'in-portal', 'PushNotification', 'TicketCreated', 'Freewheel Update: TicketCreated', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('11d371a8-7fd5-5ddb-8d59-618acabbddeb', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'b306fadd-d8cb-50aa-a7ff-30e41bdf58b6', 'in-portal', 'PushNotification', 'StatusUpdated', 'Freewheel Update: StatusUpdated', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('732cff9b-f788-5208-b2ce-d69506db0053', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'a2b9510b-f557-5503-9065-fbdb52c26821', 'in-portal', 'PushNotification', 'ServiceCompleted', 'Freewheel Update: ServiceCompleted', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('bf2fd35b-8344-5fd4-a151-d4384b13c8ef', 'f9f1273d-e868-53e8-a423-d318c71b7bac', '24f71e42-3db3-579c-b209-95c3134fea51', 'in-portal', 'PushNotification', 'InvoiceAvailable', 'Freewheel Update: InvoiceAvailable', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('664fdee2-1bce-543e-b639-b9ba119da8a7', '65c5a851-86db-562d-ae79-121047a7746c', '7dce4a41-91de-572d-bb26-92b205a0c404', 'in-portal', 'PushNotification', 'ServiceReminder3Day', 'Freewheel Update: ServiceReminder3Day', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('f93380f9-5039-52c6-b18d-1cac8acd6b53', '763754b3-0e47-597d-b76f-fab229bd1477', 'aa44ee09-a319-53d1-89e8-8a0ff30ae86d', 'in-portal', 'PushNotification', 'TicketCreated', 'Freewheel Update: TicketCreated', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('c7134092-1369-5a58-8401-d0552c11f5c8', 'f85c3328-b719-54de-8031-5974c928d885', '8078c4a9-3263-52fd-ac5e-735b57552692', 'in-portal', 'PushNotification', 'StatusUpdated', 'Freewheel Update: StatusUpdated', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('f5b5116d-2ff1-52d9-893b-a6976142ba00', 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', 'ab83ba46-68ec-5da1-934a-38aaabcb2aa0', 'in-portal', 'PushNotification', 'ServiceCompleted', 'Freewheel Update: ServiceCompleted', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('d7303da4-7357-5ab8-ae03-7bc0c978bb41', '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '16139a29-dec1-5986-9d35-fe3a4726fc70', 'in-portal', 'PushNotification', 'InvoiceAvailable', 'Freewheel Update: InvoiceAvailable', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('69f0a907-a2e8-5b8e-80db-320e8a51f004', 'eb015660-48de-5cf9-8a71-db8e063245d2', 'd6324627-50bb-50ce-bbbf-6066eac1641f', 'in-portal', 'PushNotification', 'ServiceReminder3Day', 'Freewheel Update: ServiceReminder3Day', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('393815c8-2a3b-5c97-95ab-9a51d8f799b4', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'fff0d2f3-ff0c-5b35-9e5c-f077abc9fd25', 'in-portal', 'PushNotification', 'TicketCreated', 'Freewheel Update: TicketCreated', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('5f142e03-511a-5dcd-b0dc-83b7479627f8', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', '4e448c26-dfc5-5356-ad8a-a5a141b6b119', 'in-portal', 'PushNotification', 'StatusUpdated', 'Freewheel Update: StatusUpdated', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('2ba08db4-76ee-5438-9ca0-c08859ea7604', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'ca191e08-8030-5bb6-bba6-b4ef1bfef0cf', 'in-portal', 'PushNotification', 'ServiceCompleted', 'Freewheel Update: ServiceCompleted', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('54fc311a-afde-575e-a4ab-15af5ccff862', 'f9f1273d-e868-53e8-a423-d318c71b7bac', '645d94c9-dc42-59b9-af23-08d7ee65b40b', 'in-portal', 'PushNotification', 'InvoiceAvailable', 'Freewheel Update: InvoiceAvailable', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('d28cd5d4-abf5-56b2-b804-3c52b75208c8', '65c5a851-86db-562d-ae79-121047a7746c', 'e57263b5-74e8-55e0-971d-20d7421cf6de', 'in-portal', 'PushNotification', 'ServiceReminder3Day', 'Freewheel Update: ServiceReminder3Day', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('ffe38b59-8cd2-5edb-87db-eea3d0c05c70', '763754b3-0e47-597d-b76f-fab229bd1477', '613b2d52-a012-57bd-a29e-c295c45e53ef', 'in-portal', 'PushNotification', 'TicketCreated', 'Freewheel Update: TicketCreated', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('a913825d-d451-5505-b9d5-2bca4dfcd96a', 'f85c3328-b719-54de-8031-5974c928d885', '4b82fc2f-5864-520c-9c42-c0f5d9e12153', 'in-portal', 'PushNotification', 'StatusUpdated', 'Freewheel Update: StatusUpdated', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('840b1be7-0ff8-592f-a3d6-93c503417c0f', 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', 'b8e3bfd2-04c9-575a-8a32-350e1820308c', 'in-portal', 'PushNotification', 'ServiceCompleted', 'Freewheel Update: ServiceCompleted', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('a29d9f44-e3d6-5cdd-b9d5-60f9934821c4', '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '0720f436-a4df-5641-9865-19eb6c9261a0', 'in-portal', 'PushNotification', 'InvoiceAvailable', 'Freewheel Update: InvoiceAvailable', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('2d0cdd7e-12c9-59af-89b2-cedffcb5f908', 'eb015660-48de-5cf9-8a71-db8e063245d2', 'f7c7f299-2697-5d98-af44-83f66bdfd9d7', 'in-portal', 'PushNotification', 'ServiceReminder3Day', 'Freewheel Update: ServiceReminder3Day', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('cfaf9638-8df6-5618-bf76-f857b848e2dd', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', '9180abd2-114a-5d95-abd4-7c8e097a057a', 'in-portal', 'PushNotification', 'TicketCreated', 'Freewheel Update: TicketCreated', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('266fee07-d989-5f98-a0b0-88773a65ed42', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', '4ddf9322-6dcc-55d5-8122-5230df84e035', 'in-portal', 'PushNotification', 'StatusUpdated', 'Freewheel Update: StatusUpdated', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('d6acc53e-fac8-5a77-9db3-7ddf79e2fde9', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', '7b340474-0310-5cdb-97f9-a77f36d6cbb9', 'in-portal', 'PushNotification', 'ServiceCompleted', 'Freewheel Update: ServiceCompleted', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('e0d147f8-15a1-5fed-9fdc-b58acfa7911c', 'f9f1273d-e868-53e8-a423-d318c71b7bac', '8207fa31-4ec5-5f5d-897a-a2a3925305c1', 'in-portal', 'PushNotification', 'InvoiceAvailable', 'Freewheel Update: InvoiceAvailable', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('80bc28db-dd38-5f47-afbf-6b6ebc444b1f', '65c5a851-86db-562d-ae79-121047a7746c', 'f131e73d-4c31-50f1-830c-54a710f654fd', 'in-portal', 'PushNotification', 'ServiceReminder3Day', 'Freewheel Update: ServiceReminder3Day', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('d435e2d8-bd90-5eec-9fa5-1f4439a57d27', '763754b3-0e47-597d-b76f-fab229bd1477', 'cac47380-f016-5fad-bca4-01f448305d41', 'in-portal', 'PushNotification', 'TicketCreated', 'Freewheel Update: TicketCreated', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('603f8e93-b653-5e16-a1d7-2b90730c7b5d', 'f85c3328-b719-54de-8031-5974c928d885', 'de6777c1-5e79-5b1c-bf82-a7411e951e2b', 'in-portal', 'PushNotification', 'StatusUpdated', 'Freewheel Update: StatusUpdated', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('781b1547-5851-56e3-a749-cd3281cbe9bf', 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', 'a30699c9-3043-5c27-bdab-96ee01d7e771', 'in-portal', 'PushNotification', 'ServiceCompleted', 'Freewheel Update: ServiceCompleted', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('8d4a30da-b548-51bc-aa2c-c9197f8e730c', '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '5695fbc7-2388-575e-aca8-781b547ec4db', 'in-portal', 'PushNotification', 'InvoiceAvailable', 'Freewheel Update: InvoiceAvailable', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('d1e40817-9bee-5f9f-b62e-169ddf71d01d', 'eb015660-48de-5cf9-8a71-db8e063245d2', 'ed8bae3e-4df8-5f27-b6fd-8133c16c09bd', 'in-portal', 'PushNotification', 'ServiceReminder3Day', 'Freewheel Update: ServiceReminder3Day', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('e1e36b4e-b2b5-5232-afbd-0e6617feb431', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'afbc5b5f-f708-50e2-8744-cdb1790e8e5a', 'in-portal', 'PushNotification', 'TicketCreated', 'Freewheel Update: TicketCreated', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('42a3bf47-469b-5a39-8746-eeff5e77dc06', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'b306fadd-d8cb-50aa-a7ff-30e41bdf58b6', 'in-portal', 'PushNotification', 'StatusUpdated', 'Freewheel Update: StatusUpdated', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('e1259972-b4ed-56f1-af31-6f78f93738c3', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'a2b9510b-f557-5503-9065-fbdb52c26821', 'in-portal', 'PushNotification', 'ServiceCompleted', 'Freewheel Update: ServiceCompleted', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('9a665208-470d-50ae-8567-01f70514a777', 'f9f1273d-e868-53e8-a423-d318c71b7bac', '24f71e42-3db3-579c-b209-95c3134fea51', 'in-portal', 'PushNotification', 'InvoiceAvailable', 'Freewheel Update: InvoiceAvailable', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('9234584d-5912-5115-98a0-7c362a24cc50', '65c5a851-86db-562d-ae79-121047a7746c', '7dce4a41-91de-572d-bb26-92b205a0c404', 'in-portal', 'PushNotification', 'ServiceReminder3Day', 'Freewheel Update: ServiceReminder3Day', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('f028ff99-156b-5b51-ab48-47df16e74de4', '763754b3-0e47-597d-b76f-fab229bd1477', 'aa44ee09-a319-53d1-89e8-8a0ff30ae86d', 'in-portal', 'PushNotification', 'TicketCreated', 'Freewheel Update: TicketCreated', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('23002d63-e96a-5ca7-b215-9369d8a90181', 'f85c3328-b719-54de-8031-5974c928d885', '8078c4a9-3263-52fd-ac5e-735b57552692', 'in-portal', 'PushNotification', 'StatusUpdated', 'Freewheel Update: StatusUpdated', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('2e7aea3d-9a97-5526-9e9d-ce3d6b8a795d', 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', 'ab83ba46-68ec-5da1-934a-38aaabcb2aa0', 'in-portal', 'PushNotification', 'ServiceCompleted', 'Freewheel Update: ServiceCompleted', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('87a6843a-4b63-5618-825d-399f81e8508e', '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '16139a29-dec1-5986-9d35-fe3a4726fc70', 'in-portal', 'PushNotification', 'InvoiceAvailable', 'Freewheel Update: InvoiceAvailable', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('65de3e77-87c3-51db-b0af-f8681b88a88e', 'eb015660-48de-5cf9-8a71-db8e063245d2', 'd6324627-50bb-50ce-bbbf-6066eac1641f', 'in-portal', 'PushNotification', 'ServiceReminder3Day', 'Freewheel Update: ServiceReminder3Day', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('5d3b8634-8a7c-55fb-962f-23c19cc9d052', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'fff0d2f3-ff0c-5b35-9e5c-f077abc9fd25', 'in-portal', 'PushNotification', 'TicketCreated', 'Freewheel Update: TicketCreated', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('9a63c364-9e4e-5da9-994a-35a39765dc45', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', '4e448c26-dfc5-5356-ad8a-a5a141b6b119', 'in-portal', 'PushNotification', 'StatusUpdated', 'Freewheel Update: StatusUpdated', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('d8de5d57-bfd5-5ac6-a3e6-f06fcfd7542e', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'ca191e08-8030-5bb6-bba6-b4ef1bfef0cf', 'in-portal', 'PushNotification', 'ServiceCompleted', 'Freewheel Update: ServiceCompleted', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('bf50ad8a-05b3-5462-b784-169ee8ae7b54', 'f9f1273d-e868-53e8-a423-d318c71b7bac', '645d94c9-dc42-59b9-af23-08d7ee65b40b', 'in-portal', 'PushNotification', 'InvoiceAvailable', 'Freewheel Update: InvoiceAvailable', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('00643c96-1971-5745-a5de-8b555ea74de9', '65c5a851-86db-562d-ae79-121047a7746c', 'e57263b5-74e8-55e0-971d-20d7421cf6de', 'in-portal', 'PushNotification', 'ServiceReminder3Day', 'Freewheel Update: ServiceReminder3Day', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('9c889d76-c4c3-572b-8355-29f9bb3bbea4', '763754b3-0e47-597d-b76f-fab229bd1477', '613b2d52-a012-57bd-a29e-c295c45e53ef', 'in-portal', 'PushNotification', 'TicketCreated', 'Freewheel Update: TicketCreated', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('152179fd-aa59-5a55-8f35-28cbb8e8f049', 'f85c3328-b719-54de-8031-5974c928d885', '4b82fc2f-5864-520c-9c42-c0f5d9e12153', 'in-portal', 'PushNotification', 'StatusUpdated', 'Freewheel Update: StatusUpdated', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('69889130-20ca-5b79-b841-711cd90fd54d', 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', 'b8e3bfd2-04c9-575a-8a32-350e1820308c', 'in-portal', 'PushNotification', 'ServiceCompleted', 'Freewheel Update: ServiceCompleted', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('45a4958d-bb37-5d17-b8e5-8f3f0c1b2113', '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '0720f436-a4df-5641-9865-19eb6c9261a0', 'in-portal', 'PushNotification', 'InvoiceAvailable', 'Freewheel Update: InvoiceAvailable', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.NotificationLogs (Id, CustomerId, TicketId, Recipient, Channel, NotificationType, Subject, BodyPreview, Status, CreatedAt)
VALUES ('0296bb5b-f78c-5bd8-ad7c-69f0827705a3', 'eb015660-48de-5cf9-8a71-db8e063245d2', 'f7c7f299-2697-5d98-af44-83f66bdfd9d7', 'in-portal', 'PushNotification', 'ServiceReminder3Day', 'Freewheel Update: ServiceReminder3Day', 'In-portal notification record (no external delivery).', 'Delivered', '2026-12-19T10:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('56c3a433-b747-5042-9c17-1c2988ede5bf', 'Tickets', '9180abd2-114a-5d95-abd4-7c8e097a057a', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('4ad4c11f-3fe4-5a5b-908b-77241f4f0858', 'Tickets', 'aece1d1a-b3a8-5538-a228-faf439efd86b', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('33cc4075-c74d-5612-adf5-4e3237362d45', 'Tickets', '25af821e-b8da-5421-afa9-1388b5636505', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('85628e67-b9f6-5f46-a93d-b8f234628e1d', 'Tickets', '34482879-1b7b-5462-bf41-63506f83a3fc', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('78d65b42-7892-50f8-9af4-22c8dc334228', 'Tickets', '068e587d-eaca-5391-ad7c-464f37609fd7', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('89deda2b-c8a7-5aef-b5ab-ffb547a00fb0', 'Tickets', '4ddf9322-6dcc-55d5-8122-5230df84e035', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('f8066f0f-5497-5110-94b8-bb4a3169651a', 'Tickets', '13775e99-96c3-51f5-b9d8-48042a5dd905', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('7614e0d2-e517-5e42-9c3a-9bca9d84b01d', 'Tickets', 'b941b376-5f2b-54c7-92a5-af8693f880ef', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('a97780b0-ff74-559e-a50e-19af8defaea4', 'Tickets', '45dc732c-e3e5-57dc-9a8a-016804c14b6b', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('7f488827-5693-5f41-ad60-5e05b7d467fb', 'Tickets', '0bc11065-b409-51a3-9e79-400ad2b80899', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('8acff988-18c5-5fe1-81d3-ce9121d19e5b', 'Tickets', '7b340474-0310-5cdb-97f9-a77f36d6cbb9', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('dd5672f5-3f54-5844-abc3-98abd5b52a8b', 'Tickets', 'c60fdf87-18dc-5975-b849-4bfa21ed0a43', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('ad6518a7-9bf7-502d-8777-9b31dc322d78', 'Tickets', '7c665bcf-5442-5664-b2b9-a622ca147c9b', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('0dc76626-63bb-5bff-9f64-dffe685f7f04', 'Tickets', '5d5eb49c-87b2-569f-bb6c-ff3440c1b721', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('4bbd1269-f24f-586d-8880-01c6d2a9c51f', 'Tickets', '883e41d9-f8fa-5756-be31-9a5b81b2acda', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('0c4c8ca2-343d-508a-ba6e-855b96db3e99', 'Tickets', '8207fa31-4ec5-5f5d-897a-a2a3925305c1', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('4c753479-52b0-5984-a20d-2b463b2e67eb', 'Tickets', 'f974d6ff-7f35-5dc9-8255-f33eb3019e24', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('8a653194-369a-5996-b257-ed5f1df7d30b', 'Tickets', '0ea04b29-40d4-5aaa-bf58-2935ec3e4bea', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('eea5c80d-02e9-5d8b-a102-430b07e95e81', 'Tickets', '46547b7b-aa85-5262-b029-f42e0014610b', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('51eba03e-d0de-54a8-ac1f-bd7ce5c10174', 'Tickets', 'd6f9aa26-bd88-5188-95c2-4dd96dbf3db0', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('09400db4-4392-51f9-b749-ad2c466f1b48', 'Tickets', 'f131e73d-4c31-50f1-830c-54a710f654fd', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('8fc5d7e8-263a-54bf-a41f-ef8fb1df0e40', 'Tickets', '7fe9c330-9531-5731-a2d3-4e0bf9facf39', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('6592257a-9a2d-57db-a665-3caff366b2b3', 'Tickets', 'bfd0ead7-45a3-5b53-a578-5737f27cfedf', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('cee32f91-23ea-596a-891c-2acc8764d921', 'Tickets', '18705891-8700-53a5-8b29-04a954a5b63e', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('3e6c70a5-96b3-55c9-9722-f88d9ba300b6', 'Tickets', 'eabc7911-e7ba-56c7-ad9d-da5f932dc4f3', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('c64c62a4-e48e-5364-a053-25036fafe88c', 'Tickets', 'cac47380-f016-5fad-bca4-01f448305d41', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('41fbf84e-451e-5700-926c-e20818c66355', 'Tickets', '63538219-01f4-5e03-b29d-7d259807c830', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('4632686e-7ea8-56c3-889f-3cab095b6715', 'Tickets', '5cb6c28c-5472-5687-a3b2-bf01a79db757', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('afa8c0f5-91eb-52b2-8855-289a710307b6', 'Tickets', 'ef49dafe-288a-5497-b926-6bafc076e122', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('012c2295-fe1b-5ff3-bcd4-41807e08fd76', 'Tickets', 'ef34211c-0934-56f8-ac67-dd606ee6e38c', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('adf3a5b9-16d4-5c32-b387-4ae95328ce39', 'Tickets', 'de6777c1-5e79-5b1c-bf82-a7411e951e2b', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('87a2f89d-a6f4-5a90-9ebe-d4a8a99518e7', 'Tickets', '27c8d5f4-988d-5a6f-8e18-d45499b1ebc5', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('892ef386-aeee-5b57-bc6a-f04ac2292761', 'Tickets', 'a551fc71-eef8-57cb-b831-9622815c6708', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('567cf881-3cd2-5d71-a1bc-cbfdfd4b99fe', 'Tickets', '1bc1f3f5-3cb8-5940-9cc6-0e1f687ca94e', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('e01752d4-4bb1-5521-979f-5d4f7a284e64', 'Tickets', '3f5d7e83-4eb7-55e7-b470-7c3cbf02b067', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('afcab8db-e433-51c0-9d01-fe42a1dedfbc', 'Tickets', 'a30699c9-3043-5c27-bdab-96ee01d7e771', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('2b7d75a6-0201-5017-b6c1-0102fe30e02e', 'Tickets', '4b978519-590e-5560-88ca-01a0a1b45b82', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('9f3ff83b-7da9-5477-850a-17f01de1ab09', 'Tickets', '8547e117-92b5-5b19-8ad4-1e043cc94017', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('dfac64c2-8aca-52f4-9a43-eefc128ae03a', 'Tickets', '50f123d4-7be7-5351-983a-ab6dd7033500', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.AuditLogs (Id, TableName, RecordId, Action, ChangedByUserId, OldValues, NewValues, Timestamp)
VALUES ('291e299b-6d16-5982-be32-0236fc9e4af5', 'Tickets', 'aafd4957-74b0-5898-9dd5-f9ef0b8c83c1', 'STATUS_CHANGE', '7745ec40-f812-5749-99fe-08ad50991a8d', '{"status":"In Progress"}'::jsonb, '{"status":"Completed"}'::jsonb, '2026-12-15T16:00:00+05:30')
ON CONFLICT (Id) DO NOTHING;

COMMIT;
